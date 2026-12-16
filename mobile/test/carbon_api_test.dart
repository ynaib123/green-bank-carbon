import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:greenbank_mobile/data/carbon_api.dart';
import 'package:greenbank_mobile/models/carbon_activity.dart';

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
    'fetches a filtered activity page and parses pagination metadata',
    () async {
      server.listen((request) async {
        expect(request.method, 'GET');
        expect(request.uri.path, '/api/transactions');
        expect(request.uri.queryParameters, {
          'page': '1',
          'size': '2',
          'category': 'TRANSPORT',
          'search': 'train',
        });
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'content': [_activityJson()],
            'number': 1,
            'size': 2,
            'totalElements': 5,
            'totalPages': 3,
          }),
        );
        await request.response.close();
      });

      final page = await api.fetchActivityPage(
        page: 1,
        size: 2,
        category: 'TRANSPORT',
        search: 'train',
      );

      expect(page.items.single.id, 12);
      expect(page.page, 1);
      expect(page.totalElements, 5);
      expect(page.totalPages, 3);
      expect(page.hasPrevious, isTrue);
      expect(page.hasNext, isTrue);
    },
  );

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

  test(
    'includes a stable client request id for retry-safe offline sync',
    () async {
      server.listen((request) async {
        final bytes = await request.fold<List<int>>(
          [],
          (result, chunk) => result..addAll(chunk),
        );
        final payload = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
        expect(payload['clientRequestId'], 'user-7-request-42');
        request.response.statusCode = HttpStatus.created;
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(_activityJson()));
        await request.response.close();
      });

      await api.createActivity(
        category: 'TRANSPORT',
        amount: 25,
        clientRequestId: 'user-7-request-42',
      );
    },
  );

  test('updates an activity and preserves its transaction metadata', () async {
    server.listen((request) async {
      expect(request.method, 'PUT');
      expect(request.uri.path, '/api/transactions/12');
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
      expect(payload['merchantCategory'], 'GROCERIES');
      expect(payload['amount'], 55.75);
      expect(payload['countryCode'], 'MA');
      expect(payload['channel'], 'MOBILE');
      expect(payload['currency'], 'MAD');
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(_activityJson(category: 'GROCERIES')));
      await request.response.close();
    });

    final activity = await api.updateActivity(
      activity: CarbonActivity(
        id: 12,
        category: 'TRANSPORT',
        amount: 25,
        currency: 'MAD',
        carbonKg: 0.1,
        createdAt: DateTime(2026, 12, 15),
      ),
      category: 'GROCERIES',
      amount: 55.75,
    );

    expect(activity.category, 'GROCERIES');
  });

  test('deletes an activity through the transaction API', () async {
    server.listen((request) async {
      expect(request.method, 'DELETE');
      expect(request.uri.path, '/api/transactions/12');
      expect(
        request.headers.value(HttpHeaders.authorizationHeader),
        'Bearer test-access-token',
      );
      request.response.statusCode = HttpStatus.noContent;
      await request.response.close();
    });

    await api.deleteActivity(12);
  });

  test('loads and joins challenges using the authenticated API', () async {
    server.listen((request) async {
      expect(
        request.headers.value(HttpHeaders.authorizationHeader),
        'Bearer test-access-token',
      );
      request.response.headers.contentType = ContentType.json;
      if (request.uri.path == '/api/challenges') {
        expect(request.method, 'GET');
        request.response.write(jsonEncode([_challengeJson()]));
      } else if (request.uri.path == '/api/challenges/me') {
        expect(request.method, 'GET');
        request.response.write(jsonEncode([_progressJson()]));
      } else {
        expect(request.method, 'POST');
        expect(request.uri.path, '/api/challenges/8/join');
        request.response.statusCode = HttpStatus.created;
        request.response.write(jsonEncode(_progressJson()));
      }
      await request.response.close();
    });

    final challenges = await api.fetchChallenges();
    final progress = await api.fetchMyChallengeProgress();
    final joined = await api.joinChallenge(8);

    expect(challenges.single.title, 'Semaine légère');
    expect(progress.single.currentKgCo2e, 3.2);
    expect(joined.withinTarget, isTrue);
  });

  test('parses the dashboard category breakdown', () async {
    server.listen((request) async {
      expect(request.method, 'GET');
      expect(request.uri.path, '/api/dashboard');
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode({
          'from': '2026-12-01',
          'to': '2026-12-15',
          'totalCarbonKgCo2e': 0.1,
          'activityCount': 1,
          'byCategory': [
            {'category': 'TRANSPORT', 'carbonKgCo2e': 0.1},
          ],
        }),
      );
      await request.response.close();
    });

    final dashboard = await api.fetchDashboard();

    expect(dashboard.byCategory.single.category, 'TRANSPORT');
    expect(dashboard.byCategory.single.carbonKgCo2e, 0.1);
  });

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

  test('reads user and administrator claims from the access token', () {
    final apiWithAdminToken = CarbonApi(
      baseUrl: 'http://localhost:${server.port}',
      accessToken: _jwtToken({
        'sub': '7',
        'roles': ['ADMIN'],
      }),
    );

    expect(apiWithAdminToken.userId, 7);
    expect(apiWithAdminToken.canAdmin, isTrue);
  });

  test(
    'loads administrator categories using the protected API client',
    () async {
      server.listen((request) async {
        expect(request.method, 'GET');
        expect(request.uri.path, '/api/admin/categories');
        expect(
          request.headers.value(HttpHeaders.authorizationHeader),
          'Bearer test-access-token',
        );
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode([
            {'code': 'TRANSPORT', 'displayName': 'Transport', 'active': true},
          ]),
        );
        await request.response.close();
      });

      final categories = await api.fetchAdminCategories();

      expect(categories.single.code, 'TRANSPORT');
      expect(categories.single.active, isTrue);
    },
  );
}

String _jwtToken(Map<String, Object> claims) {
  final payload = base64Url
      .encode(utf8.encode(jsonEncode(claims)))
      .replaceAll('=', '');
  return 'header.$payload.signature';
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

Map<String, Object> _challengeJson() => {
  'id': 8,
  'title': 'Semaine légère',
  'description': 'Garde tes émissions sous contrôle cette semaine.',
  'targetKgCo2e': 10.0,
  'startsOn': '2026-12-01',
  'endsOn': '2026-12-31',
  'active': true,
};

Map<String, Object> _progressJson() => {
  'challengeId': 8,
  'title': 'Semaine légère',
  'targetKgCo2e': 10.0,
  'currentKgCo2e': 3.2,
  'withinTarget': true,
};
