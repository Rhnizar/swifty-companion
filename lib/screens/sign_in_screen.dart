import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/auth_service.dart';
import '../data/student_repository.dart';
import '../theme.dart';
import '../widgets/facets.dart';
import 'profile_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({
    super.key,
    required this.session,
    required this.repository,
  });

  final Session session;
  final StudentRepository repository;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  int _attempt = 0;
  bool _waiting = false;
  String? _error;

  /// Can be called again while waiting, because a browser doesn't tell us when
  /// the 42 window was closed. Only the latest attempt counts.
  Future<void> _signIn() async {
    final attempt = ++_attempt;
    setState(() {
      _waiting = true;
      _error = null;
    });
    String? error;
    try {
      await widget.session.signIn();
    } on SignInException catch (e) {
      error = e.message;
    }
    if (!mounted || attempt != _attempt) return;
    if (error != null) {
      setState(() {
        _waiting = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          session: widget.session,
          repository: widget.repository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the text at most 432 wide. A ConstrainedBox would make
    // SliverFillRemaining measure the wrong height.
    final side = math.max(24.0, (MediaQuery.sizeOf(context).width - 432) / 2);
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              children: [
                const Expanded(child: Facets()),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(side, 24, side, 40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Swifty Companion',
                          style: TextStyle(
                            fontSize: 40,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.8,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'See your 42 profile, and look up any other '
                          'student by login.',
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.5,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 28),
                        FilledButton(
                          onPressed: _signIn,
                          child: Text(
                            _waiting
                                ? 'Open 42 sign-in again'
                                : 'Sign in with 42',
                          ),
                        ),
                        if (_error case final error?) ...[
                          const SizedBox(height: 12),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              error,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.4,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        const Text(
                          'You’ll enter your password on the 42 intra '
                          'website, then come back here.',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
