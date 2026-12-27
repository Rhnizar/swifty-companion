import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class Tokens {
  const Tokens({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  factory Tokens.fromJson(Map<String, dynamic> json) => Tokens(
    accessToken: json['access_token'] as String,
    refreshToken: json['refresh_token'] as String?,
    expiresAt: DateTime.parse(json['expires_at'] as String),
  );

  final String accessToken;
  final String? refreshToken;
  final DateTime expiresAt;

  Map<String, dynamic> toJson() => {
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'expires_at': expiresAt.toIso8601String(),
  };
}

abstract interface class TokenStore {
  Future<Tokens?> read();
  Future<void> write(Tokens tokens);
  Future<void> clear();
}

/// Keeps the tokens encrypted on the device.
class SecureTokenStore implements TokenStore {
  const SecureTokenStore();

  static const _key = 'tokens';
  static const _storage = FlutterSecureStorage();

  @override
  Future<Tokens?> read() async {
    final value = await _storage.read(key: _key);
    if (value == null) return null;
    return Tokens.fromJson(jsonDecode(value) as Map<String, dynamic>);
  }

  @override
  Future<void> write(Tokens tokens) =>
      _storage.write(key: _key, value: jsonEncode(tokens));

  @override
  Future<void> clear() => _storage.delete(key: _key);
}
