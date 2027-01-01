import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swifty_companion/data/student_repository.dart';
import 'package:swifty_companion/main.dart';
import 'package:swifty_companion/models/student.dart';

import 'sample_student_repository.dart';

class _WithPhoto extends SampleStudentRepository {
  const _WithPhoto();

  /// A 1x1 image.
  @override
  Future<Uint8List?> photo(Student student) async => base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );
}

Future<void> _open(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  StudentRepository repository = const SampleStudentRepository(),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(SwiftyApp(repository: repository));
}

Future<void> _search(WidgetTester tester, String login) async {
  await tester.enterText(find.byType(TextField), login);
  await tester.ensureVisible(find.byType(FilledButton));
  await tester.tap(find.byType(FilledButton));
  await tester.pumpAndSettle();
}

void main() {
  test('level percentage is the decimal part', () {
    expect(levelPercent(7.42), 42);
    expect(levelPercent(4.68), 68);
    expect(levelPercent(0), 0);
    expect(levelPercent(9.999), 99);
  });

  testWidgets('search shows details, skills and projects', (tester) async {
    await _open(tester, repository: const _WithPhoto());
    await _search(tester, ' JDoe ');
    expect(find.text('Jane Doe'), findsOneWidget);
    expect(find.text('Level 7.42'), findsOneWidget);
    expect(find.text('Hidden'), findsOneWidget);
    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.text('35%'), findsOneWidget);
    expect(find.bySemanticsLabel('Profile picture'), findsOneWidget);
    await tester.tap(find.text('Projects'));
    await tester.pumpAndSettle();
    expect(find.text('libft'), findsOneWidget);
    expect(find.text('Failed'), findsNWidgets(2));
  });

  testWidgets('going back allows another search', (tester) async {
    await _open(tester);
    await _search(tester, 'asmith');
    expect(find.text('Alex Smith'), findsOneWidget);
    expect(find.text('+33 6 00 00 00 00'), findsOneWidget);
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Find a 42 student'), findsOneWidget);
    await _search(tester, 'newbie');
    expect(find.text('No skills yet'), findsOneWidget);
  });

  testWidgets('the keyboard can start a search', (tester) async {
    await _open(tester);
    await tester.enterText(find.byType(TextField), 'asmith');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    // Nothing moves while waiting for the answer, so let the time pass.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Alex Smith'), findsOneWidget);
  });

  testWidgets('every error is shown on the search page', (tester) async {
    await _open(tester);
    await _search(tester, '  ');
    expect(find.text('Enter a login to search.'), findsOneWidget);
    await _search(tester, 'nobody');
    expect(find.text(StudentError.notFound.message), findsOneWidget);
    for (final error in StudentError.values) {
      await _search(tester, error.name);
      expect(find.text(error.message), findsOneWidget);
    }
    await _search(tester, 'jdoe');
    expect(find.text('Jane Doe'), findsOneWidget);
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
      await _open(tester, size: size);
      await _search(tester, 'nobody');
      await _search(tester, 'jdoe');
      expect(find.text('Jane Doe'), findsOneWidget);
      if (size.width >= 900) expect(find.text('libft'), findsOneWidget);
    });
  }
}
