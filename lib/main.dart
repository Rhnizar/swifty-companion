import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'config.dart';
import 'data/api_student_repository.dart';
import 'data/student_repository.dart';
import 'data/token_service.dart';
import 'screens/search_screen.dart';
import 'theme.dart';

void main() {
  final client = http.Client();
  runApp(
    SwiftyApp(
      repository: ApiStudentRepository(
        tokens: TokenService(
          clientId: AppConfig.clientId,
          clientSecret: AppConfig.clientSecret,
          apiBase: AppConfig.apiBase,
          client: client,
        ),
        client: client,
        apiBase: AppConfig.apiBase,
        photoBase: AppConfig.photoBase,
      ),
    ),
  );
}

class SwiftyApp extends StatelessWidget {
  const SwiftyApp({super.key, required this.repository});

  final StudentRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Swifty Companion',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: SearchScreen(repository: repository),
    );
  }
}
