import 'dart:typed_data';

import 'package:swifty_companion/models/student.dart';
import 'package:swifty_companion/data/student_repository.dart';

/// Made-up students for the tests.
///
/// Searching the name of an error (`offline`, `timeout`, `server`...) shows
/// that error.
class SampleStudentRepository implements StudentRepository {
  const SampleStudentRepository({
    this.delay = const Duration(milliseconds: 700),
  });

  final Duration delay;

  @override
  Future<Student> me() => byLogin('jdoe');

  @override
  Future<Uint8List?> photo(Student student) async => null;

  @override
  Future<Student> byLogin(String login) async {
    await Future<void>.delayed(delay);
    for (final error in StudentError.values) {
      if (error.name.toLowerCase() == login) throw StudentException(error);
    }
    return _students[login] ??
        (throw const StudentException(StudentError.notFound));
  }
}

const _students = {
  'jdoe': Student(
    login: 'jdoe',
    displayName: 'Jane Doe',
    level: 7.42,
    wallet: 120,
    evaluationPoints: 5,
    email: 'jdoe@student.42.fr',
    skills: [
      Skill('Unix', 8.35),
      Skill('Rigor', 7.80),
      Skill('Algorithms & AI', 6.64),
      Skill('Imperative programming', 5.21),
      Skill('Graphics', 4.90),
      Skill('Network & system administration', 3.47),
      Skill('Web', 2.15),
    ],
    projects: [
      Project('minishell', mark: 101, passed: true),
      Project('philosophers', mark: 0, passed: false),
      Project('push_swap', mark: 84, passed: true),
      Project('get_next_line', mark: 112, passed: true),
      Project('ft_printf', mark: 42, passed: false),
      Project('libft', mark: 125, passed: true),
    ],
  ),
  'asmith': Student(
    login: 'asmith',
    displayName: 'Alex Smith',
    level: 4.68,
    wallet: 35,
    evaluationPoints: 2,
    email: 'asmith@student.42.fr',
    location: 'e1r4p7',
    skills: [
      Skill('Unix', 5.12),
      Skill('Algorithms & AI', 4.75),
      Skill('Rigor', 4.30),
      Skill('Imperative programming', 3.66),
      Skill('Graphics', 2.40),
    ],
    projects: [
      Project('push_swap', mark: 58, passed: false),
      Project('get_next_line', mark: 100, passed: true),
      Project('ft_printf', mark: 100, passed: true),
      Project('libft', mark: 115, passed: true),
    ],
  ),
  // A brand-new student with nothing to show yet.
  'newbie': Student(
    login: 'newbie',
    displayName: 'New Student',
    level: 0,
    wallet: 0,
    evaluationPoints: 5,
  ),
};
