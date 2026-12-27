import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/student.dart';
import '../theme.dart';

const _mutedStyle = TextStyle(fontSize: 14, color: AppColors.muted);

/// Photo, name, level and details.
class ProfileSummary extends StatelessWidget {
  const ProfileSummary({
    super.key,
    required this.student,
    this.photo,
    this.onSignOut,
  });

  final Student student;
  final Future<Uint8List?>? photo;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final percent = levelPercent(student.level);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _Photo(photo),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    student.displayName,
                    style: const TextStyle(
                      fontSize: 26,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    student.login,
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppColors.muted,
                    ),
                  ),
                  if (onSignOut != null)
                    TextButton(
                      onPressed: onSignOut,
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      child: const Text('Sign out'),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 12,
          children: [
            Text(
              'Level ${student.level.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            Text(
              '$percent% to level ${student.level.floor() + 1}',
              style: _mutedStyle,
            ),
          ],
        ),
        const SizedBox(height: 8),
        _Bar(percent: percent, height: 10),
        const SizedBox(height: 18),
        _Detail('Email', student.email),
        _Detail('Location', student.location),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _Detail('Wallet', '${student.wallet} ₳')),
            const SizedBox(width: 12),
            Expanded(
              child: _Detail(
                'Evaluation points',
                '${student.evaluationPoints}',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo(this.photo);

  final Future<Uint8List?>? photo;

  @override
  Widget build(BuildContext context) {
    const placeholder = ColoredBox(
      color: AppColors.surfaceHigh,
      child: Icon(Icons.person, size: 48, color: AppColors.muted),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox.square(
        dimension: 96,
        child: FutureBuilder(
          future: photo,
          builder: (context, snapshot) => switch (snapshot.data) {
            null => placeholder,
            final bytes => Image.memory(
              bytes,
              fit: BoxFit.cover,
              semanticLabel: 'Profile picture',
              errorBuilder: (_, _, _) => placeholder,
            ),
          },
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.label, this.value);

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _mutedStyle),
          const SizedBox(height: 2),
          Text(value ?? 'Unavailable', style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.percent, required this.height});

  final int percent;
  final double height;

  @override
  Widget build(BuildContext context) {
    // The percentage is always written next to the bar.
    return ExcludeSemantics(
      child: LinearProgressIndicator(
        value: percent / 100,
        minHeight: height,
        backgroundColor: AppColors.track,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

/// Switches between skills and projects on narrow screens.
class ProfileTabs extends StatefulWidget {
  const ProfileTabs({super.key, required this.student});

  final Student student;

  @override
  State<ProfileTabs> createState() => _ProfileTabsState();
}

class _ProfileTabsState extends State<ProfileTabs>
    with SingleTickerProviderStateMixin {
  late final _controller = TabController(length: 2, vsync: this)
    ..addListener(() => setState(() {}));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabBar(
          controller: _controller,
          indicatorSize: TabBarIndicatorSize.tab,
          labelColor: AppColors.text,
          unselectedLabelColor: AppColors.muted,
          dividerColor: AppColors.track,
          labelStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          tabs: const [
            Tab(text: 'Skills'),
            Tab(text: 'Projects'),
          ],
        ),
        const SizedBox(height: 18),
        _controller.index == 0
            ? SkillList(widget.student.skills)
            : ProjectList(widget.student.projects),
      ],
    );
  }
}

class SkillList extends StatelessWidget {
  const SkillList(this.skills, {super.key});

  final List<Skill> skills;

  @override
  Widget build(BuildContext context) {
    if (skills.isEmpty) return const Text('No skills yet', style: _mutedStyle);
    return Column(
      children: [
        for (final skill in skills)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        skill.name,
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      skill.level.toStringAsFixed(2),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text('${skill.percent}%', style: _mutedStyle),
                  ],
                ),
                const SizedBox(height: 6),
                _Bar(percent: skill.percent, height: 6),
              ],
            ),
          ),
      ],
    );
  }
}

class ProjectList extends StatelessWidget {
  const ProjectList(this.projects, {super.key});

  final List<Project> projects;

  @override
  Widget build(BuildContext context) {
    if (projects.isEmpty) {
      return const Text('No finished projects yet', style: _mutedStyle);
    }
    return Column(
      children: [for (final project in projects) _ProjectRow(project)],
    );
  }
}

class _ProjectRow extends StatelessWidget {
  const _ProjectRow(this.project);

  final Project project;

  @override
  Widget build(BuildContext context) {
    final color = project.passed ? AppColors.accent : AppColors.error;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.surfaceHigh)),
      ),
      child: Row(
        children: [
          Icon(project.passed ? Icons.check : Icons.close, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(project.name, style: const TextStyle(fontSize: 16)),
          ),
          const SizedBox(width: 12),
          Text(
            project.passed ? 'Passed' : 'Failed',
            style: TextStyle(fontSize: 14, color: color),
          ),
          const SizedBox(width: 12),
          Text(
            '${project.mark ?? '–'}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
