import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swifty_companion/data/auth_service.dart';
import 'package:swifty_companion/data/student_repository.dart';
import 'package:swifty_companion/main.dart';
import 'package:swifty_companion/models/student.dart';

import 'sample_student_repository.dart';

class _FakeSession implements Session {
  _FakeSession({this.error});

  String? error;

  @override
  Future<void> signIn() async {
    if (error case final error?) throw SignInException(error);
  }

  @override
  Future<void> signOut() async {}
}

/// Fails the first time my profile is loaded, then works.
class _FailsOnce implements StudentRepository {
  final _sample = const SampleStudentRepository(delay: Duration.zero);
  bool _failed = false;

  @override
  Future<Student> me() async {
    if (_failed) return _sample.me();
    _failed = true;
    throw const StudentException(StudentError.offline);
  }

  @override
  Future<Student> byLogin(String login) => _sample.byLogin(login);

  /// A 1x1 image.
  @override
  Future<Uint8List?> photo(Student student) async => base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );
}

Future<void> _signIn(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  StudentRepository repository = const SampleStudentRepository(),
  Session? session,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    SwiftyApp(session: session ?? _FakeSession(), repository: repository),
  );
  await tester.ensureVisible(find.text('Sign in with 42'));
  await tester.tap(find.text('Sign in with 42'));
  await tester.pumpAndSettle();
}

Future<void> _search(WidgetTester tester, String login) async {
  await tester.enterText(find.byType(TextField), login);
  await tester.tap(find.byTooltip('Search'));
  await tester.pumpAndSettle();
}

void main() {
  test('level percentage is the decimal part', () {
    expect(levelPercent(7.42), 42);
    expect(levelPercent(4.68), 68);
    expect(levelPercent(0), 0);
    expect(levelPercent(9.999), 99);
  });

  testWidgets('sign in shows my profile, skills and projects', (tester) async {
    await _signIn(tester);
    expect(find.text('Jane Doe'), findsOneWidget);
    expect(find.text('Level 7.42'), findsOneWidget);
    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.text('35%'), findsOneWidget);
    await tester.tap(find.text('Projects'));
    await tester.pumpAndSettle();
    expect(find.text('libft'), findsOneWidget);
    expect(find.text('Failed'), findsNWidgets(2));
  });

  testWidgets('back from a second search returns to my profile', (
    tester,
  ) async {
    await _signIn(tester);
    await _search(tester, ' ASmith ');
    expect(find.text('Alex Smith'), findsOneWidget);
    await _search(tester, 'newbie');
    expect(find.text('No skills yet'), findsOneWidget);
    await tester.tap(find.byTooltip('Back to my profile'));
    await tester.pumpAndSettle();
    expect(find.text('Jane Doe'), findsOneWidget);
  });

  testWidgets('search errors keep my profile visible', (tester) async {
    await _signIn(tester);
    await _search(tester, '  ');
    expect(find.text('Enter a login to search.'), findsOneWidget);
    await _search(tester, 'nobody');
    expect(find.text(StudentError.notFound.message), findsOneWidget);
    for (final error in StudentError.values) {
      await _search(tester, error.name);
      expect(find.text(error.message), findsOneWidget);
    }
    expect(find.text('Jane Doe'), findsOneWidget);
  });

  testWidgets('my profile can be retried after an error', (tester) async {
    await _signIn(tester, repository: _FailsOnce());
    expect(find.text(StudentError.offline.message), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Jane Doe'), findsOneWidget);
    expect(find.bySemanticsLabel('Profile picture'), findsOneWidget);
  });

  testWidgets('a failed sign-in shows why and can be retried', (tester) async {
    final session = _FakeSession(error: 'Refused');
    await _signIn(tester, session: session);
    expect(find.text('Refused'), findsOneWidget);
    session.error = null;
    await tester.tap(find.text('Sign in with 42'));
    await tester.pumpAndSettle();
    expect(find.text('Jane Doe'), findsOneWidget);
  });

  testWidgets('a returning user goes straight to the profile', (tester) async {
    await tester.pumpWidget(
      SwiftyApp(
        session: _FakeSession(),
        repository: const SampleStudentRepository(),
        signedIn: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Jane Doe'), findsOneWidget);
  });

  testWidgets('sign out returns to sign in', (tester) async {
    await _signIn(tester);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in with 42'), findsOneWidget);
  });

  // Overflowing layouts make these fail.
  for (final size in const [
    Size(320, 568),
    Size(844, 390),
    Size(640, 1000),
    Size(900, 700),
    Size(1024, 768),
  ]) {
    testWidgets('fits a ${size.width}x${size.height} screen', (tester) async {
      await _signIn(tester, size: size);
      expect(find.text('Jane Doe'), findsOneWidget);
      expect(find.text('Skills'), findsOneWidget);
      if (size.width >= 900) expect(find.text('libft'), findsOneWidget);
    });
  }
}
