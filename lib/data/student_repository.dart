import 'dart:typed_data';

import '../models/student.dart';

/// Everything that can go wrong when loading a student.
enum StudentError {
  notFound('No student has this login. Check the spelling and try again.'),
  offline('You’re offline. Connect to the internet, then try again.'),
  timeout('The 42 API didn’t answer. Try again.'),
  rateLimited('Too many searches. Wait a moment, then try again.'),
  forbidden('You don’t have access to this student.'),
  unauthorized('42 refused the app’s UID and secret. Check the .env file.'),
  notConfigured('The 42 UID and secret are missing. Fill in the .env file.'),
  server('The 42 API is having problems. Try again in a few minutes.');

  const StudentError(this.message);

  final String message;
}

class StudentException implements Exception {
  const StudentException(this.error);

  final StudentError error;
}

/// Where the screens get students from.
abstract interface class StudentRepository {
  /// Throws a [StudentException] when the student can't be loaded.
  Future<Student> byLogin(String login);

  /// The profile picture, or null when there is none or it can't be loaded.
  Future<Uint8List?> photo(Student student);
}
