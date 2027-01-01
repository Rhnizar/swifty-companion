import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/student_repository.dart';
import '../models/student.dart';
import '../theme.dart';
import '../widgets/facets.dart';
import 'profile_screen.dart';

/// The first view: looks up a login, and shows any error under the field.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.repository});

  final StudentRepository repository;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  bool _searching = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_searching) return;
    final login = _controller.text.trim().toLowerCase();
    if (login.isEmpty) {
      setState(() => _error = 'Enter a login to search.');
      return;
    }
    setState(() {
      _searching = true;
      _error = null;
    });
    Student? student;
    String? error;
    try {
      student = await widget.repository.byLogin(login);
    } on StudentException catch (e) {
      error = e.error.message;
    }
    if (!mounted) return;
    setState(() {
      _searching = false;
      _error = error;
    });
    if (student != null) {
      FocusScope.of(context).unfocus();
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              ProfileScreen(repository: widget.repository, student: student!),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the form at most 432 wide. A ConstrainedBox would make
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
                          'Find a 42 student',
                          style: TextStyle(
                            fontSize: 40,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.8,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Enter a login to see their level, skills and '
                          'projects.',
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.5,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 28),
                        TextField(
                          controller: _controller,
                          readOnly: _searching,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.search,
                          // Keeps the keyboard open, to fix a wrong login.
                          onEditingComplete: () {},
                          onSubmitted: (_) => _search(),
                          style: const TextStyle(fontSize: 18),
                          decoration: InputDecoration(
                            labelText: 'Login',
                            errorText: _error,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _searching ? null : _search,
                          child: Text(_searching ? 'Searching…' : 'Search'),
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
