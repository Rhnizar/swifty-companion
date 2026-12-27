import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:http/http.dart' as http;

import 'student_repository.dart';
import 'token_store.dart';

class SignInException implements Exception {
  const SignInException(this.message);

  final String message;
}

/// What the screens need to know about signing in.
abstract interface class Session {
  /// Throws a [SignInException] when it fails.
  Future<void> signIn();
  Future<void> signOut();
}

/// Opens [url] in the browser and returns the address 42 redirects to.
typedef BrowserSignIn = Future<String> Function(Uri url, String callbackScheme);

Future<String> _openBrowser(Uri url, String callbackScheme) =>
    FlutterWebAuth2.authenticate(
      url: url.toString(),
      callbackUrlScheme: callbackScheme,
    );

/// Signs in with 42 (OAuth2 authorization code flow) and provides the access
/// token. One token is kept and reused, and renewed when it expires.
class AuthService implements Session {
  AuthService({
    required this.clientId,
    required this.clientSecret,
    required this.redirectUri,
    required this.apiBase,
    required this._client,
    required this._store,
    this._browserSignIn = _openBrowser,
  });

  static const _timeout = Duration(seconds: 15);

  final String clientId;
  final String clientSecret;
  final String redirectUri;
  final Uri apiBase;
  final http.Client _client;
  final TokenStore _store;
  final BrowserSignIn _browserSignIn;

  Tokens? _tokens;
  Future<String>? _refreshing;

  /// Loads the tokens saved earlier. Returns whether there were any.
  Future<bool> restore() async {
    try {
      _tokens = await _store.read();
    } catch (_) {
      // Unreadable tokens are the same as none: the user signs in again.
      _tokens = null;
    }
    return _tokens != null;
  }

  @override
  Future<void> signIn() async {
    if (clientId.isEmpty || clientSecret.isEmpty || redirectUri.isEmpty) {
      throw const SignInException(
        'The 42 UID and secret are missing. Fill in the .env file, then '
        'start the app again.',
      );
    }
    // Checked when 42 answers, to make sure the answer is to our request.
    final random = Random.secure();
    final state = base64UrlEncode(
      List.generate(24, (_) => random.nextInt(256)),
    );
    final url = Uri.https('api.intra.42.fr', '/oauth/authorize', {
      'client_id': clientId,
      'redirect_uri': redirectUri,
      'response_type': 'code',
      'scope': 'public',
      'state': state,
    });

    final Map<String, String> answer;
    try {
      final result = await _browserSignIn(url, Uri.parse(redirectUri).scheme);
      answer = Uri.parse(result).queryParameters;
    } on PlatformException {
      throw const SignInException(
        'You’re not signed in. Sign in with 42 and authorize the app.',
      );
    }
    final code = answer['code'];
    if (answer['error'] != null || code == null) {
      throw const SignInException(
        'You’re not signed in. Sign in with 42 and authorize the app.',
      );
    }
    if (answer['state'] != state) {
      throw const SignInException('Sign-in couldn’t be verified. Try again.');
    }

    try {
      final response = await _requestToken({
        'grant_type': 'authorization_code',
        'code': code,
        'redirect_uri': redirectUri,
      });
      if (response.statusCode == 401 || response.statusCode == 400) {
        throw const SignInException(
          '42 refused the sign-in. Check the UID, secret and redirect URI.',
        );
      }
      await _save(_parseTokens(response));
    } on StudentException catch (e) {
      throw SignInException(e.error.message);
    }
  }

  @override
  Future<void> signOut() async {
    _tokens = null;
    await _store.clear();
  }

  /// A valid access token. Pass the token 42 refused as [rejected] to renew it
  /// before its expiration date.
  Future<String> accessToken({String? rejected}) async {
    final tokens = _tokens;
    if (tokens == null) {
      throw const StudentException(StudentError.sessionEnded);
    }
    final expiresSoon = tokens.expiresAt.isBefore(
      DateTime.now().add(const Duration(minutes: 1)),
    );
    if (!expiresSoon && tokens.accessToken != rejected) {
      return tokens.accessToken;
    }
    // Simultaneous requests share one renewal: a refresh token works once.
    return _refreshing ??= _refresh(tokens)
        .whenComplete(() => _refreshing = null);
  }

  Future<String> _refresh(Tokens old) async {
    final refreshToken = old.refreshToken;
    if (refreshToken == null) {
      await signOut();
      throw const StudentException(StudentError.sessionEnded);
    }
    final response = await _requestToken({
      'grant_type': 'refresh_token',
      'refresh_token': refreshToken,
    });
    final signedOutMeanwhile = !identical(_tokens, old);
    if (response.statusCode == 400 || response.statusCode == 401) {
      if (!signedOutMeanwhile) await signOut();
      throw const StudentException(StudentError.sessionEnded);
    }
    final tokens = _parseTokens(response, previousRefreshToken: refreshToken);
    if (signedOutMeanwhile) {
      throw const StudentException(StudentError.sessionEnded);
    }
    await _save(tokens);
    return tokens.accessToken;
  }

  Future<void> _save(Tokens tokens) async {
    _tokens = tokens;
    try {
      await _store.write(tokens);
    } catch (_) {
      // Still signed in, but only until the app is closed.
    }
  }

  Future<http.Response> _requestToken(Map<String, String> parameters) =>
      sendRequest(
        () => _client
            .post(
              apiBase.replace(path: '/oauth/token'),
              body: {
                'client_id': clientId,
                'client_secret': clientSecret,
                ...parameters,
              },
            )
            .timeout(_timeout),
      );

  Tokens _parseTokens(http.Response response, {String? previousRefreshToken}) {
    if (response.statusCode == 429) {
      throw const StudentException(StudentError.rateLimited);
    }
    try {
      final json = jsonDecode(response.body);
      if (response.statusCode == 200 && json is Map<String, dynamic>) {
        if (json case {
          'access_token': final String accessToken,
          'expires_in': final num expiresIn,
        }) {
          return Tokens(
            accessToken: accessToken,
            refreshToken:
                json['refresh_token'] as String? ?? previousRefreshToken,
            expiresAt: DateTime.now().add(Duration(seconds: expiresIn.toInt())),
          );
        }
      }
    } on FormatException {
      // Not JSON: handled below.
    }
    throw const StudentException(StudentError.server);
  }
}

/// Runs a request, turning connection problems into [StudentException]s.
Future<http.Response> sendRequest(
  Future<http.Response> Function() request,
) async {
  try {
    return await request();
  } on TimeoutException {
    throw const StudentException(StudentError.timeout);
  } on Exception {
    throw const StudentException(StudentError.offline);
  }
}
