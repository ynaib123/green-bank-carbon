import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class TokenStore {
  Future<String?> read();

  Future<void> write(String token);

  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore({
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  }) : _storage = storage;

  static const _tokenKey = 'green_bank_access_token';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: _tokenKey);

  @override
  Future<void> write(String token) =>
      _storage.write(key: _tokenKey, value: token);

  @override
  Future<void> clear() => _storage.delete(key: _tokenKey);
}

abstract interface class AuthRepository {
  Future<void> login({required String email, required String password});

  Future<void> register({required String email, required String password});

  Future<void> logout();
}

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository({required this.baseUrl, required this.tokenStore});

  final String baseUrl;
  final TokenStore tokenStore;

  @override
  Future<void> login({required String email, required String password}) =>
      _authenticate('login', email, password);

  @override
  Future<void> register({required String email, required String password}) =>
      _authenticate('register', email, password);

  @override
  Future<void> logout() => tokenStore.clear();

  Future<void> _authenticate(
    String endpoint,
    String email,
    String password,
  ) async {
    final client = HttpClient();
    try {
      final uri = Uri.parse('$baseUrl/api/auth/$endpoint');
      final request = await client.postUrl(uri);
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode({'email': email.trim(), 'password': password}));
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        var message = 'Authentification impossible (${response.statusCode}).';
        try {
          final decoded = jsonDecode(body) as Map<String, dynamic>;
          if (decoded['message'] is String) {
            message = decoded['message'] as String;
          }
        } on FormatException {
          // Keep the HTTP status message when the server does not return JSON.
        }
        throw HttpException(message, uri: uri);
      }

      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final token = decoded['accessToken'];
      if (token is! String || token.isEmpty) {
        throw const FormatException('Le serveur n’a pas retourné de jeton.');
      }
      await tokenStore.write(token);
    } finally {
      client.close(force: true);
    }
  }
}
