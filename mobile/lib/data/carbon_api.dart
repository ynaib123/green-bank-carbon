import 'dart:convert';
import 'dart:io';

import '../models/carbon_activity.dart';
import '../models/carbon_dashboard_summary.dart';

abstract interface class CarbonActivityRepository {
  Future<List<CarbonActivity>> fetchActivities();

  Future<CarbonDashboardSummary> fetchDashboard();

  Future<CarbonActivity> createActivity({
    required String category,
    required double amount,
  });
}

class CarbonApi implements CarbonActivityRepository {
  const CarbonApi({
    this.baseUrl = const String.fromEnvironment(
      'CARBON_API_BASE_URL',
      defaultValue: 'http://10.0.2.2:8081',
    ),
    required this.accessToken,
  });

  final String baseUrl;
  final String accessToken;

  @override
  Future<List<CarbonActivity>> fetchActivities() async {
    final client = HttpClient();
    try {
      final uri = Uri.parse('$baseUrl/api/transactions?page=0&size=100');
      final request = await client.getUrl(uri);
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $accessToken',
      );
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'Chargement des activités impossible (${response.statusCode}).',
          uri: uri,
        );
      }

      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final items = decoded['content'] as List<dynamic>;
      return items
          .map(
            (item) =>
                CarbonActivity.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList();
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<CarbonDashboardSummary> fetchDashboard() async {
    final client = HttpClient();
    try {
      final uri = Uri.parse('$baseUrl/api/dashboard');
      final request = await client.getUrl(uri);
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $accessToken',
      );
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'Chargement du tableau de bord impossible (${response.statusCode}).',
          uri: uri,
        );
      }
      return CarbonDashboardSummary.fromJson(
        Map<String, dynamic>.from(jsonDecode(body) as Map),
      );
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<CarbonActivity> createActivity({
    required String category,
    required double amount,
  }) async {
    final client = HttpClient();
    try {
      final uri = Uri.parse('$baseUrl/api/transactions');
      final request = await client.postUrl(uri);
      request.headers.contentType = ContentType.json;
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $accessToken',
      );
      request.write(
        jsonEncode({
          'merchantCategory': category,
          'countryCode': 'MA',
          'channel': 'MOBILE',
          'amount': amount,
          'currency': 'MAD',
        }),
      );
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'Enregistrement impossible (${response.statusCode}).',
          uri: uri,
        );
      }
      return CarbonActivity.fromJson(
        Map<String, dynamic>.from(jsonDecode(body) as Map),
      );
    } finally {
      client.close(force: true);
    }
  }
}
