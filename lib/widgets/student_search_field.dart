import 'package:flutter/material.dart';

import '../data/student_repository.dart';
import '../models/student.dart';

/// Looks up a login, and shows any error right under the field.
class StudentSearchField extends StatefulWidget {
  const StudentSearchField({
    super.key,
    required this.repository,
    required this.onFound,
    this.initialLogin = '',
  });

  final StudentRepository repository;
  final ValueChanged<Student> onFound;
  final String initialLogin;

  @override
  State<StudentSearchField> createState() => _StudentSearchFieldState();
}

class _StudentSearchFieldState extends State<StudentSearchField> {
  late final _controller = TextEditingController(text: widget.initialLogin);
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
    Student? found;
    String? error;
    try {
      found = await widget.repository.byLogin(login);
    } on StudentException catch (e) {
      error = e.error.message;
    }
    if (!mounted) return;
    setState(() {
      _searching = false;
      _error = error;
    });
    if (found != null) {
      _controller.text = widget.initialLogin;
      widget.onFound(found);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            enabled: !_searching,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              hintText: 'Search a login',
              errorText: _error,
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: 'Search',
          onPressed: _searching ? null : _search,
          style: IconButton.styleFrom(
            fixedSize: const Size.square(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          icon: _searching
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    semanticsLabel: 'Searching',
                  ),
                )
              : const Icon(Icons.search),
        ),
      ],
    );
  }
}
