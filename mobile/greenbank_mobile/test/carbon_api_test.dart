import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:greenbank_mobile/data/carbon_api.dart';

void main() {
  late HttpServer server;
  late CarbonApi api;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    api = CarbonApi(
      baseUrl: 'http://${server.address.address}:${server.port}',
      accessToken: 'test-access-token',
    );
  });

  tearDown(() async {
    await server.close(force: true);
  });

  test('fetches and parses a user activity list', () async {
    server.listen((request) async {
      expect(request.method, 'GET');
      expect(request.uri.path, '/api/transactions');
      expect(request.uri.queryParameters['page'], '0');
      expect(request.uri.queryParameters['size'], '100');
      expect(
        request.headers.value(HttpHeaders.authorizationHeader),
        'Bearer test-access-token',
      );
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode({
          'content': [_activityJson()],
        }),
      );
      await request.response.close();
    });

    final activities = await api.fetchActivities();

    expect(activities, hasLength(1));
    expect(activities.single.category, 'TRANSPORT');
    expect(activities.single.carbonKg, 0.1);
  });

  test(
    'posts an activity using the existing transaction API contract',
    () async {
      server.listen((request) async {
        expect(request.method, 'POST');
        expect(request.uri.path, '/api/transactions');
        expect(
          request.headers.value(HttpHeaders.authorizationHeader),
          'Bearer test-access-token',
        );
        final requestBytes = await request.fold<List<int>>(
          [],
          (bytes, chunk) => bytes..addAll(chunk),
        );
        final payload =
            jsonDecode(utf8.decode(requestBytes)) as Map<String, dynamic>;
        expect(payload.containsKey('userId'), isFalse);
        expect(payload['merchantCategory'], 'GROCERIES');
        expect(payload['amount'], 42.5);
        request.response.statusCode = HttpStatus.created;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode(_activityJson(category: 'GROCERIES')),
        );
        await request.response.close();
      });

      final activity = await api.createActivity(
        category: 'GROCERIES',
        amount: 42.5,
      );

      expect(activity.category, 'GROCERIES');
      expect(activity.carbonKg, 0.1);
    },
  );

  test('reports non-success API responses', () async {
    server.listen((request) async {
      request.response.statusCode = HttpStatus.serviceUnavailable;
      request.response.write('unavailable');
      await request.response.close();
    });

    await expectLater(
      api.fetchActivities(),
      throwsA(
        isA<HttpException>().having(
          (error) => error.message,
          'message',
          contains('503'),
        ),
      ),
    );
  });
}

Map<String, Object> _activityJson({String category = 'TRANSPORT'}) => {
  'id': 12,
  'userId': 7,
  'merchantCategory': category,
  'countryCode': 'MA',
  'channel': 'MOBILE',
  'amount': 42.5,
  'currency': 'MAD',
  'createdAt': '2026-12-15T12:00:00Z',
  'carbonKg': 0.1,
};
