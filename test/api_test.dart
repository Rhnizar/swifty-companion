import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:swifty_companion/data/api_student_repository.dart';
import 'package:swifty_companion/data/student_repository.dart';
import 'package:swifty_companion/data/token_service.dart';
import 'package:swifty_companion/models/student.dart';

/// A pretend 42 server. Each token request gives access1, then access2...
class _Fake42 {
  final tokenRequests = <Map<String, String>>[];
  int userRequests = 0;
  int tokenStatus = 200;
  int tokenSeconds = 7200;
  Set<String> refusedTokens = {};
  Future<http.Response> Function(http.Request)? onUser;

  late final client = MockClient((request) async {
    if (request.url.path == '/oauth/token') {
      tokenRequests.add(request.bodyFields);
      await Future<void>.delayed(Duration.zero);
      if (tokenStatus != 200) return http.Response('{}', tokenStatus);
      return http.Response(
        jsonEncode({
          'access_token': 'access${tokenRequests.length}',
          'expires_in': tokenSeconds,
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

  late final repository = repositoryWith(clientId: 'uid');

  ApiStudentRepository repositoryWith({required String clientId}) =>
      ApiStudentRepository(
        tokens: TokenService(
          clientId: clientId,
          clientSecret: 'secret',
          apiBase: Uri.parse('https://api.intra.42.fr'),
          client: client,
        ),
        client: client,
        apiBase: Uri.parse('https://api.intra.42.fr'),
        photoBase: Uri.parse('https://cdn.intra.42.fr'),
      );
}

final _userJson = <String, dynamic>{
  'login': 'jdoe',
  'usual_full_name': 'Jané Doe',
  'email': 'jdoe@student.42.fr',
  'phone': 'hidden',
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
      expect(student.phone, 'hidden');
      expect(student.location, isNull);
    });

    test('can have almost everything missing', () {
      final student = Student.fromJson({'login': 'new', 'image': null});
      expect(student.displayName, 'new');
      expect(student.phone, isNull);
      expect(student.level, 0);
      expect(student.projects, isEmpty);
    });
  });

  group('token', () {
    test('is requested once, then reused', () async {
      final student = await fake.repository.byLogin('jdoe');
      expect(student.displayName, 'Jané Doe');
      await fake.repository.byLogin('jdoe');
      await fake.repository.photo(student);
      expect(fake.tokenRequests, hasLength(1));
      expect(fake.tokenRequests.single['grant_type'], 'client_credentials');
    });

    test('is shared by simultaneous requests', () async {
      await Future.wait([
        fake.repository.byLogin('jdoe'),
        fake.repository.byLogin('jdoe'),
      ]);
      expect(fake.tokenRequests, hasLength(1));
    });

    test('is replaced when it expires', () async {
      fake.tokenSeconds = 0;
      await fake.repository.byLogin('jdoe');
      fake.tokenSeconds = 7200;
      await fake.repository.byLogin('jdoe');
      await fake.repository.byLogin('jdoe');
      expect(fake.tokenRequests, hasLength(2));
    });

    test('is replaced when 42 refuses it early', () async {
      await fake.repository.byLogin('jdoe');
      fake.refusedTokens = {'access1'};
      expect((await fake.repository.byLogin('jdoe')).login, 'jdoe');
      expect(fake.tokenRequests, hasLength(2));
    });

    test('problems are reported, and don’t block the next try', () async {
      fake.tokenStatus = 401;
      await expectLater(
        fake.repository.byLogin('jdoe'),
        _fails(StudentError.unauthorized),
      );
      fake.tokenStatus = 503;
      await expectLater(
        fake.repository.byLogin('jdoe'),
        _fails(StudentError.server),
      );
      fake.tokenStatus = 200;
      expect((await fake.repository.byLogin('jdoe')).login, 'jdoe');
      await expectLater(
        fake.repositoryWith(clientId: '').byLogin('jdoe'),
        _fails(StudentError.notConfigured),
      );
    });
  });

  group('photo', () {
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
      expect(sent?.headers['Authorization'], 'Bearer access1');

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
    for (final (status, error) in [
      (403, StudentError.forbidden),
      (404, StudentError.notFound),
      (429, StudentError.rateLimited),
      (500, StudentError.server),
    ]) {
      test('$status', () {
        fake.onUser = (_) async => http.Response('{}', status);
        return expectLater(fake.repository.byLogin('jdoe'), _fails(error));
      });
    }

    test('no network, and an unreadable answer', () async {
      fake.onUser = (_) async => throw const SocketException('down');
      await expectLater(
        fake.repository.byLogin('jdoe'),
        _fails(StudentError.offline),
      );
      fake.onUser = (_) async => http.Response('<html>', 200);
      await expectLater(
        fake.repository.byLogin('jdoe'),
        _fails(StudentError.server),
      );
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
