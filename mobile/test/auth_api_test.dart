import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:greenbank_mobile/data/auth_api.dart';

class MemoryTokenStore implements TokenStore {
  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String value) async => token = value;

  @override
  Future<void> clear() async => token = null;
}

void main() {
  late HttpServer server;
  late MemoryTokenStore tokenStore;
  late ApiAuthRepository repository;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    tokenStore = MemoryTokenStore();
    repository = ApiAuthRepository(
      baseUrl: 'http://${server.address.address}:${server.port}',
      tokenStore: tokenStore,
    );
  });

  tearDown(() async {
    await server.close(force: true);
  });

  test('registers and stores the access token', () async {
    server.listen((request) async {
      expect(request.uri.path, '/api/auth/register');
      final bytes = await request.fold<List<int>>(
        [],
        (result, chunk) => result..addAll(chunk),
      );
      final body = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      expect(body['email'], 'student@example.com');
      expect(body['password'], 'correct-horse-battery');
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode({'accessToken': 'jwt-value'}));
      await request.response.close();
    });

    await repository.register(
      email: ' student@example.com ',
      password: 'correct-horse-battery',
    );

    expect(await tokenStore.read(), 'jwt-value');
  });

  test('does not store a token when authentication fails', () async {
    server.listen((request) async {
      request.response.statusCode = HttpStatus.unauthorized;
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode({'message': 'Invalid email or password'}),
      );
      await request.response.close();
    });

    await expectLater(
      repository.login(
        email: 'student@example.com',
        password: 'wrong-password',
      ),
      throwsA(isA<HttpException>()),
    );
    expect(await tokenStore.read(), isNull);
  });

  test('logout clears the stored token', () async {
    tokenStore.token = 'jwt-value';

    await repository.logout();

    expect(await tokenStore.read(), isNull);
  });
}
