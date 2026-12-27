import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/student.dart';
import 'auth_service.dart';
import 'student_repository.dart';

/// Gets students from the 42 API (v2).
class ApiStudentRepository implements StudentRepository {
  ApiStudentRepository({
    required this._auth,
    required this._client,
    required this._apiBase,
    required this._photoBase,
  });

  static const _timeout = Duration(seconds: 15);
  static const _photoHost = 'cdn.intra.42.fr';
  static final _validLogin = RegExp(r'^[a-z0-9_-]+$');

  final AuthService _auth;
  final http.Client _client;
  final Uri _apiBase;
  final Uri _photoBase;

  @override
  Future<Student> me() => _load('/v2/me');

  @override
  Future<Student> byLogin(String login) async {
    if (!_validLogin.hasMatch(login)) {
      throw const StudentException(StudentError.notFound);
    }
    final student = await _load('/v2/users/$login');
    // The API also accepts numeric ids: "1" would find somebody else's login.
    if (student.login.toLowerCase() != login) {
      throw const StudentException(StudentError.notFound);
    }
    return student;
  }

  @override
  Future<Uint8List?> photo(Student student) async {
    final url = Uri.tryParse(student.imageUrl ?? '');
    // Pictures need the access token too. Never send it to another server.
    if (url == null || url.scheme != 'https' || url.host != _photoHost) {
      return null;
    }
    try {
      final token = await _auth.accessToken();
      final response = await _get(_photoBase.replace(path: url.path), token);
      return response.statusCode == 200 ? response.bodyBytes : null;
    } on StudentException {
      // The profile is still useful without its picture.
      return null;
    }
  }

  Future<Student> _load(String path) async {
    final url = _apiBase.replace(path: path);
    var token = await _auth.accessToken();
    var response = await _get(url, token);
    if (response.statusCode == 401) {
      token = await _auth.accessToken(rejected: token);
      response = await _get(url, token);
    }
    final error = switch (response.statusCode) {
      200 => null,
      401 => StudentError.sessionEnded,
      403 => StudentError.forbidden,
      404 => StudentError.notFound,
      429 => StudentError.rateLimited,
      _ => StudentError.server,
    };
    if (error != null) throw StudentException(error);
    try {
      return Student.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    } catch (_) {
      // Not the answer we know how to read.
      throw const StudentException(StudentError.server);
    }
  }

  Future<http.Response> _get(Uri url, String token) => sendRequest(
    () => _client
        .get(url, headers: {'Authorization': 'Bearer $token'})
        .timeout(_timeout),
  );
}
