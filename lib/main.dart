import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'config.dart';
import 'data/api_student_repository.dart';
import 'data/auth_service.dart';
import 'data/student_repository.dart';
import 'data/token_store.dart';
import 'screens/profile_screen.dart';
import 'screens/sign_in_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final client = http.Client();
  final auth = AuthService(
    clientId: AppConfig.clientId,
    clientSecret: AppConfig.clientSecret,
    redirectUri: AppConfig.redirectUri,
    apiBase: AppConfig.apiBase,
    client: client,
    store: const SecureTokenStore(),
  );
  final signedIn = await auth.restore();
  runApp(
    SwiftyApp(
      session: auth,
      repository: ApiStudentRepository(
        auth: auth,
        client: client,
        apiBase: AppConfig.apiBase,
        photoBase: AppConfig.photoBase,
      ),
      signedIn: signedIn,
    ),
  );
}

class SwiftyApp extends StatelessWidget {
  const SwiftyApp({
    super.key,
    required this.session,
    required this.repository,
    this.signedIn = false,
  });

  final Session session;
  final StudentRepository repository;

  /// Whether the user is still signed in from last time.
  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Swifty Companion',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: signedIn
          ? ProfileScreen(session: session, repository: repository)
          : SignInScreen(session: session, repository: repository),
    );
  }
}
