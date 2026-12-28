import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'student_repository.dart';

/// Gets the app's access token from 42 (OAuth2 client credentials flow).
///
/// One token is kept and reused for every request. A new one is only requested
/// when it expires, or when 42 refuses it.
class TokenService {
  TokenService({
    required this.clientId,
    required this.clientSecret,
    required this.apiBase,
    required this._client,
  });

  final String clientId;
  final String clientSecret;
  final Uri apiBase;
  final http.Client _client;

  String? _token;
  DateTime _expiresAt = DateTime(0);
  Future<String>? _requesting;

  /// A valid access token. Pass the token 42 refused as [rejected] to replace
  /// it before its expiration date.
  Future<String> accessToken({String? rejected}) async {
    final token = _token;
    // Renewed a little early, so it can't expire during a request.
    final expiresSoon = _expiresAt.isBefore(
      DateTime.now().add(const Duration(minutes: 1)),
    );
    if (token != null && !expiresSoon && token != rejected) return token;
    // Simultaneous requests share the same new token.
    return _requesting ??= _request().whenComplete(() => _requesting = null);
  }

  Future<String> _request() async {
    if (clientId.isEmpty || clientSecret.isEmpty) {
      throw const StudentException(StudentError.notConfigured);
    }
    final response = await sendRequest(
      () => _client.post(
        apiBase.replace(path: '/oauth/token'),
        body: {
          'grant_type': 'client_credentials',
          'client_id': clientId,
          'client_secret': clientSecret,
          'scope': 'public',
        },
      ),
    );
    final error = switch (response.statusCode) {
      200 => null,
      400 || 401 => StudentError.unauthorized,
      429 => StudentError.rateLimited,
      _ => StudentError.server,
    };
    if (error != null) throw StudentException(error);
    try {
      if (jsonDecode(response.body) case {
        'access_token': final String token,
        'expires_in': final num seconds,
      }) {
        _expiresAt = DateTime.now().add(Duration(seconds: seconds.toInt()));
        return _token = token;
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
    return await request().timeout(const Duration(seconds: 15));
  } on TimeoutException {
    throw const StudentException(StudentError.timeout);
  } on Exception {
    throw const StudentException(StudentError.offline);
  }
}
