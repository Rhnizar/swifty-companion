import 'package:flutter/material.dart';

import '../data/student_repository.dart';
import '../models/student.dart';
import '../theme.dart';
import '../widgets/profile_sections.dart';

/// The second view: everything about one student.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.repository,
    required this.student,
  });

  final StudentRepository repository;
  final Student student;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  /// Widths from which there is room for two, then three columns.
  static const _twoColumns = 640.0;
  static const _threeColumns = 900.0;

  late final _photo = widget.repository.photo(widget.student);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: TextButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: AppColors.accent,
                      textStyle: const TextStyle(fontSize: 16),
                    ),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Search'),
                  ),
                ),
                Expanded(child: _buildProfile(widget.student)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfile(Student student) {
    final summary = ProfileSummary(student: student, photo: _photo);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: width >= _twoColumns
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 260, child: summary),
                    const SizedBox(width: 32),
                    if (width >= _threeColumns) ...[
                      Expanded(
                        child: _Section('Skills', SkillList(student.skills)),
                      ),
                      const SizedBox(width: 32),
                      Expanded(
                        child: _Section(
                          'Projects',
                          ProjectList(student.projects),
                        ),
                      ),
                    ] else
                      Expanded(child: ProfileTabs(student: student)),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    summary,
                    const SizedBox(height: 16),
                    ProfileTabs(student: student),
                  ],
                ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.child);

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        child,
      ],
    );
  }
}
