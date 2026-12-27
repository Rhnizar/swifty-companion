import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:swifty_companion/data/api_student_repository.dart';
import 'package:swifty_companion/data/auth_service.dart';
import 'package:swifty_companion/data/student_repository.dart';
import 'package:swifty_companion/data/token_store.dart';
import 'package:swifty_companion/models/student.dart';

class _MemoryStore implements TokenStore {
  Tokens? tokens;

  @override
  Future<Tokens?> read() async => tokens;
  @override
  Future<void> write(Tokens tokens) async => this.tokens = tokens;
  @override
  Future<void> clear() async => tokens = null;
}

/// A pretend 42 server. Each token request gives token 1, then 2, 3...
class _Fake42 {
  final store = _MemoryStore();
  final tokenRequests = <Map<String, String>>[];
  int userRequests = 0;
  int tokenStatus = 200;
  Set<String> refusedTokens = {};
  Future<http.Response> Function(http.Request)? onUser;
  String Function(Uri url) browser = (url) =>
      'swiftycompanion://callback?code=abc&state=${url.queryParameters['state']}';

  late final client = MockClient((request) async {
    if (request.url.path == '/oauth/token') {
      tokenRequests.add(request.bodyFields);
      await Future<void>.delayed(Duration.zero);
      if (tokenStatus != 200) return http.Response('{}', tokenStatus);
      final n = tokenRequests.length;
      return http.Response(
        jsonEncode({
          'access_token': 'access$n',
          'refresh_token': 'refresh$n',
          'expires_in': 7200,
        }),
        200,
      );
    }
    userRequests++;
    final token = request.headers['Authorization']!.substring(7);
    if (refusedTokens.contains(token)) return http.Response('{}', 401);
    return onUser?.call(request) ??
        http.Response.bytes(utf8.encode(jsonEncode(_userJson)), 200);
  });

  late final auth = AuthService(
    clientId: 'uid',
    clientSecret: 'secret',
    redirectUri: 'swiftycompanion://callback',
    apiBase: Uri.parse('https://api.intra.42.fr'),
    client: client,
    store: store,
    browserSignIn: (url, _) async => browser(url),
  );

  late final repository = ApiStudentRepository(
    auth: auth,
    client: client,
    apiBase: Uri.parse('https://api.intra.42.fr'),
    photoBase: Uri.parse('https://cdn.intra.42.fr'),
  );

  Future<void> signInWith({required Duration validFor}) async {
    store.tokens = Tokens(
      accessToken: 'old',
      refreshToken: 'oldRefresh',
      expiresAt: DateTime.now().add(validFor),
    );
    await auth.restore();
  }
}

final _userJson = <String, dynamic>{
  'login': 'jdoe',
  'usual_full_name': 'Jané Doe',
  'email': 'jdoe@student.42.fr',
  'location': null,
  'wallet': 120,
  'correction_point': 5,
  'image': {
    'link': 'https://img/l.jpg',
    'versions': {'medium': 'https://img/m.jpg'},
  },
  'cursus_users': [
    {
      'level': 9.5,
      'begin_at': '2025-09-01T00:00:00Z',
      'skills': <Object>[],
      'cursus': {'kind': 'piscine'},
    },
    {
      'level': 7.42,
      'begin_at': '2024-09-01T00:00:00Z',
      'skills': [
        {'name': 'Web', 'level': 2},
        {'name': 'Unix', 'level': 8.35},
      ],
      'cursus': {'kind': 'main'},
    },
  ],
  'projects_users': [
    {
      'status': 'finished',
      'final_mark': 125,
      'validated?': true,
      'marked_at': '2024-10-01T00:00:00Z',
      'project': {'name': 'Libft'},
    },
    {
      'status': 'in_progress',
      'final_mark': null,
      'validated?': null,
      'project': {'name': 'webserv'},
    },
    {
      'status': 'finished',
      'final_mark': 0,
      'validated?': false,
      'marked_at': '2025-01-01T00:00:00Z',
      'project': {'name': 'Philosophers'},
    },
  ],
};

Matcher _fails(StudentError error) =>
    throwsA(isA<StudentException>().having((e) => e.error, 'error', error));

void main() {
  late _Fake42 fake;
  setUp(() => fake = _Fake42());

  group('student', () {
    test('is read from the API answer', () {
      final student = Student.fromJson(_userJson);
      expect(student.level, 7.42);
      expect(student.skills.map((s) => s.name), ['Unix', 'Web']);
      expect(student.projects.map((p) => p.name), ['Philosophers', 'Libft']);
      expect(student.projects.map((p) => p.passed), [false, true]);
      expect(student.imageUrl, 'https://img/m.jpg');
      expect(student.location, isNull);
    });

    test('can have almost everything missing', () {
      final student = Student.fromJson({'login': 'new', 'image': null});
      expect(student.displayName, 'new');
      expect(student.level, 0);
      expect(student.projects, isEmpty);
    });
  });

  group('sign in', () {
    test('exchanges the code once, then reuses the token', () async {
      await fake.auth.signIn();
      final me = await fake.repository.me();
      expect(me.displayName, 'Jané Doe');
      await fake.repository.byLogin('jdoe');
      await fake.repository.byLogin('jdoe');
      expect(fake.tokenRequests, hasLength(1));
      expect(fake.tokenRequests.single['grant_type'], 'authorization_code');
      expect(fake.store.tokens?.accessToken, 'access1');
    });

    test('refuses an answer with the wrong state', () async {
      fake.browser = (_) => 'swiftycompanion://callback?code=abc&state=bad';
      await expectLater(fake.auth.signIn(), throwsA(isA<SignInException>()));
      expect(fake.tokenRequests, isEmpty);
    });

    test('reports cancelling, refusing and bad credentials', () async {
      fake.browser = (_) => throw PlatformException(code: 'CANCELED');
      await expectLater(fake.auth.signIn(), throwsA(isA<SignInException>()));
      fake.browser = (_) => 'swiftycompanion://callback?error=access_denied';
      await expectLater(fake.auth.signIn(), throwsA(isA<SignInException>()));
      fake = _Fake42()..tokenStatus = 401;
      await expectLater(
        fake.auth.signIn(),
        throwsA(
          isA<SignInException>().having(
            (e) => e.message,
            'message',
            contains('secret'),
          ),
        ),
      );
    });
  });

  group('expired token', () {
    test('is renewed once for simultaneous requests', () async {
      await fake.signInWith(validFor: const Duration(seconds: -1));
      await Future.wait([
        fake.repository.me(),
        fake.repository.byLogin('jdoe'),
      ]);
      expect(fake.tokenRequests, hasLength(1));
      expect(fake.tokenRequests.single['refresh_token'], 'oldRefresh');
      expect(fake.store.tokens?.refreshToken, 'refresh1');
    });

    test('is renewed when 42 refuses it early', () async {
      await fake.signInWith(validFor: const Duration(hours: 1));
      fake.refusedTokens = {'old'};
      expect((await fake.repository.me()).login, 'jdoe');
      expect(fake.userRequests, 2);
    });

    test('ends the session when it can’t be renewed', () async {
      await fake.signInWith(validFor: const Duration(seconds: -1));
      fake.tokenStatus = 401;
      await expectLater(
        fake.repository.me(),
        _fails(StudentError.sessionEnded),
      );
      expect(fake.store.tokens, isNull);
    });

    test('keeps the session when 42 is only unavailable', () async {
      await fake.signInWith(validFor: const Duration(seconds: -1));
      fake.tokenStatus = 503;
      await expectLater(fake.repository.me(), _fails(StudentError.server));
      expect(fake.store.tokens, isNotNull);
    });
  });

  group('photo', () {
    setUp(() => fake.signInWith(validFor: const Duration(hours: 1)));

    Student withImage(String url) => Student.fromJson({
      'login': 'jdoe',
      'image': {'link': url},
    });

    test('is loaded with the token, from 42 only', () async {
      http.Request? sent;
      fake.onUser = (request) async {
        sent = request;
        return http.Response.bytes([1, 2, 3], 200);
      };
      final photo = await fake.repository.photo(
        withImage('https://cdn.intra.42.fr/users/abc/jdoe.jpg'),
      );
      expect(photo, [1, 2, 3]);
      expect(
        sent?.url.toString(),
        'https://cdn.intra.42.fr/users/abc/jdoe.jpg',
      );
      expect(sent?.headers['Authorization'], 'Bearer old');

      sent = null;
      for (final url in [
        'https://example.com/users/abc/jdoe.jpg',
        'http://cdn.intra.42.fr/users/abc/jdoe.jpg',
      ]) {
        expect(await fake.repository.photo(withImage(url)), isNull);
      }
      expect(sent, isNull);
    });

    test('is skipped when refused', () async {
      fake.onUser = (_) async => http.Response('', 403);
      expect(
        await fake.repository.photo(
          withImage('https://cdn.intra.42.fr/users/abc/jdoe.jpg'),
        ),
        isNull,
      );
    });
  });

  group('errors', () {
    setUp(() => fake.signInWith(validFor: const Duration(hours: 1)));

    for (final (status, error) in [
      (403, StudentError.forbidden),
      (404, StudentError.notFound),
      (429, StudentError.rateLimited),
      (500, StudentError.server),
    ]) {
      test('$status', () {
        fake.onUser = (_) async => http.Response('{}', status);
        return expectLater(fake.repository.me(), _fails(error));
      });
    }

    test('no network, and an unreadable answer', () async {
      fake.onUser = (_) async => throw const SocketException('down');
      await expectLater(fake.repository.me(), _fails(StudentError.offline));
      fake.onUser = (_) async => http.Response('<html>', 200);
      await expectLater(fake.repository.me(), _fails(StudentError.server));
    });

    test('ids and odd characters are not logins', () async {
      await expectLater(
        fake.repository.byLogin('1'),
        _fails(StudentError.notFound),
      );
      final before = fake.userRequests;
      await expectLater(
        fake.repository.byLogin('../me'),
        _fails(StudentError.notFound),
      );
      expect(fake.userRequests, before);
    });
  });
}
