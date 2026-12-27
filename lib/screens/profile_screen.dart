import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/auth_service.dart';
import '../data/student_repository.dart';
import '../models/student.dart';
import '../theme.dart';
import '../widgets/profile_sections.dart';
import '../widgets/student_search_field.dart';
import 'sign_in_screen.dart';

/// Shows the signed-in user, or [student] when one was searched.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.session,
    required this.repository,
    this.student,
  });

  final Session session;
  final StudentRepository repository;
  final Student? student;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  /// Widths from which there is room for two, then three columns.
  static const _twoColumns = 640.0;
  static const _threeColumns = 900.0;

  late Student? _student = widget.student;
  Future<Uint8List?>? _photo;
  StudentError? _loadError;

  bool get _isMe => widget.student == null;

  @override
  void initState() {
    super.initState();
    if (widget.student case final student?) {
      _photo = widget.repository.photo(student);
    } else {
      _loadMe();
    }
  }

  Future<void> _loadMe() async {
    setState(() => _loadError = null);
    try {
      final me = await widget.repository.me();
      if (!mounted) return;
      setState(() {
        _student = me;
        _photo = widget.repository.photo(me);
      });
    } on StudentException catch (e) {
      if (mounted) setState(() => _loadError = e.error);
    }
  }

  void _openStudent(Student student) {
    final navigator = Navigator.of(context);
    final route = MaterialPageRoute<void>(
      builder: (_) => ProfileScreen(
        session: widget.session,
        repository: widget.repository,
        student: student,
      ),
    );
    // Going back from any searched student always returns to my profile.
    _isMe ? navigator.push(route) : navigator.pushReplacement(route);
  }

  Future<void> _signOut() async {
    await widget.session.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => SignInScreen(
          session: widget.session,
          repository: widget.repository,
        ),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final student = _student;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!_isMe)
                        IconButton(
                          tooltip: 'Back to my profile',
                          onPressed: () => Navigator.of(context).pop(),
                          color: AppColors.accent,
                          icon: const Icon(Icons.arrow_back),
                        ),
                      Expanded(
                        child: StudentSearchField(
                          initialLogin: widget.student?.login ?? '',
                          repository: widget.repository,
                          onFound: _openStudent,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: switch ((student, _loadError)) {
                    (final Student student, _) => _buildProfile(student),
                    (_, final StudentError error) => _LoadFailed(
                      error: error,
                      onRetry: _loadMe,
                      onSignIn: _signOut,
                    ),
                    _ => const Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Loading your profile',
                      ),
                    ),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfile(Student student) {
    final summary = ProfileSummary(
      student: student,
      photo: _photo,
      onSignOut: _isMe ? _signOut : null,
    );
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

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({
    required this.error,
    required this.onRetry,
    required this.onSignIn,
  });

  final StudentError error;
  final VoidCallback onRetry;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final signedOut = error == StudentError.sessionEnded;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text(
              'Your profile didn’t load',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(
              error.message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: AppColors.muted),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: signedOut ? onSignIn : onRetry,
              child: Text(signedOut ? 'Sign in' : 'Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
