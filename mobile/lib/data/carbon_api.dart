import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/carbon_admin_data.dart';
import '../models/carbon_activity.dart';
import '../models/carbon_activity_page.dart';
import '../models/carbon_challenge.dart';
import '../models/carbon_dashboard_summary.dart';

abstract interface class CarbonActivityRepository {
  Future<List<CarbonActivity>> fetchActivities();

  Future<CarbonActivityPage> fetchActivityPage({
    required int page,
    required int size,
    String category = '',
    String search = '',
  });

  Future<CarbonDashboardSummary> fetchDashboard();

  Future<CarbonActivity> createActivity({
    required String category,
    required double amount,
    String? clientRequestId,
  });

  Future<CarbonActivity> updateActivity({
    required CarbonActivity activity,
    required String category,
    required double amount,
  });

  Future<void> deleteActivity(int id);

  Future<List<CarbonChallenge>> fetchChallenges();

  Future<List<CarbonChallengeProgress>> fetchMyChallengeProgress();

  Future<CarbonChallengeProgress> joinChallenge(int challengeId);
}

abstract interface class CarbonAdminRepository {
  bool get canAdmin;

  Future<List<ActivityCategoryAdmin>> fetchAdminCategories();

  Future<ActivityCategoryAdmin> createAdminCategory(
    ActivityCategoryAdmin category,
  );

  Future<ActivityCategoryAdmin> updateAdminCategory(
    ActivityCategoryAdmin category,
  );

  Future<void> deleteAdminCategory(String code);

  Future<List<CarbonFactorAdmin>> fetchAdminFactors();

  Future<CarbonFactorAdmin> createAdminFactor(CarbonFactorAdmin factor);

  Future<CarbonFactorAdmin> updateAdminFactor(CarbonFactorAdmin factor);

  Future<void> deleteAdminFactor(int id);

  Future<List<CarbonChallenge>> fetchAdminChallenges();

  Future<CarbonChallenge> createAdminChallenge(CarbonChallenge challenge);

  Future<CarbonChallenge> updateAdminChallenge(CarbonChallenge challenge);

  Future<void> deleteAdminChallenge(int id);

  Future<List<AdminUserSummary>> fetchAdminUsers();
}

class ApiConnectionException implements Exception {
  const ApiConnectionException(this.message);

  final String message;

  @override
  String toString() => message;
}

class CarbonApi implements CarbonActivityRepository, CarbonAdminRepository {
  const CarbonApi({
    this.baseUrl = const String.fromEnvironment(
      'CARBON_API_BASE_URL',
      defaultValue: 'http://10.0.2.2:8081',
    ),
    required this.accessToken,
  });

  final String baseUrl;
  final String accessToken;

  int get userId {
    final subject = _tokenClaims()['sub'];
    if (subject is! String) {
      throw const FormatException(
        'Le jeton ne contient pas d’identifiant utilisateur.',
      );
    }
    final id = int.tryParse(subject);
    if (id == null || id <= 0) {
      throw const FormatException(
        'L’identifiant utilisateur du jeton est invalide.',
      );
    }
    return id;
  }

  @override
  bool get canAdmin {
    final claims = _tokenClaims();
    final roles = claims['roles'];
    return roles is List && roles.contains('ADMIN');
  }

  @override
  Future<List<CarbonActivity>> fetchActivities() async {
    final activityPage = await fetchActivityPage(page: 0, size: 100);
    return activityPage.items;
  }

  @override
  Future<CarbonActivityPage> fetchActivityPage({
    required int page,
    required int size,
    String category = '',
    String search = '',
  }) async {
    final queryParameters = <String, String>{
      'page': '$page',
      'size': '$size',
      if (category.isNotEmpty) 'category': category,
      if (search.isNotEmpty) 'search': search,
    };
    final query = Uri(queryParameters: queryParameters).query;
    final body = await _sendRequest(
      method: 'GET',
      path: '/api/transactions?$query',
      failureMessage: 'Chargement des activités impossible',
    );
    return CarbonActivityPage.fromJson(
      Map<String, dynamic>.from(jsonDecode(body) as Map),
    );
  }

  @override
  Future<CarbonDashboardSummary> fetchDashboard() async {
    final body = await _sendRequest(
      method: 'GET',
      path: '/api/dashboard',
      failureMessage: 'Chargement du tableau de bord impossible',
    );
    return CarbonDashboardSummary.fromJson(
      Map<String, dynamic>.from(jsonDecode(body) as Map),
    );
  }

  @override
  Future<CarbonActivity> createActivity({
    required String category,
    required double amount,
    String? clientRequestId,
  }) async {
    final body = await _sendRequest(
      method: 'POST',
      path: '/api/transactions',
      failureMessage: 'Enregistrement impossible',
      payload: _activityPayload(
        category: category,
        amount: amount,
        countryCode: 'MA',
        channel: 'MOBILE',
        currency: 'MAD',
        clientRequestId: clientRequestId,
      ),
    );
    return CarbonActivity.fromJson(
      Map<String, dynamic>.from(jsonDecode(body) as Map),
    );
  }

  @override
  Future<CarbonActivity> updateActivity({
    required CarbonActivity activity,
    required String category,
    required double amount,
  }) async {
    final body = await _sendRequest(
      method: 'PUT',
      path: '/api/transactions/${activity.id}',
      failureMessage: 'Modification impossible',
      payload: _activityPayload(
        category: category,
        amount: amount,
        countryCode: activity.countryCode,
        channel: activity.channel,
        currency: activity.currency,
      ),
    );
    return CarbonActivity.fromJson(
      Map<String, dynamic>.from(jsonDecode(body) as Map),
    );
  }

  @override
  Future<void> deleteActivity(int id) async {
    await _sendRequest(
      method: 'DELETE',
      path: '/api/transactions/$id',
      failureMessage: 'Suppression impossible',
    );
  }

  @override
  Future<List<CarbonChallenge>> fetchChallenges() async {
    final body = await _sendRequest(
      method: 'GET',
      path: '/api/challenges',
      failureMessage: 'Chargement des défis impossible',
    );
    return (jsonDecode(body) as List<dynamic>)
        .map(
          (item) =>
              CarbonChallenge.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  @override
  Future<List<CarbonChallengeProgress>> fetchMyChallengeProgress() async {
    final body = await _sendRequest(
      method: 'GET',
      path: '/api/challenges/me',
      failureMessage: 'Chargement de ta progression impossible',
    );
    return (jsonDecode(body) as List<dynamic>)
        .map(
          (item) => CarbonChallengeProgress.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  @override
  Future<CarbonChallengeProgress> joinChallenge(int challengeId) async {
    final body = await _sendRequest(
      method: 'POST',
      path: '/api/challenges/$challengeId/join',
      failureMessage: 'Inscription au défi impossible',
    );
    return CarbonChallengeProgress.fromJson(
      Map<String, dynamic>.from(jsonDecode(body) as Map),
    );
  }

  @override
  Future<List<ActivityCategoryAdmin>> fetchAdminCategories() async {
    final body = await _sendRequest(
      method: 'GET',
      path: '/api/admin/categories',
      failureMessage: 'Chargement des catégories impossible',
    );
    return (jsonDecode(body) as List<dynamic>)
        .map(
          (item) => ActivityCategoryAdmin.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  @override
  Future<ActivityCategoryAdmin> createAdminCategory(
    ActivityCategoryAdmin category,
  ) async {
    final body = await _sendRequest(
      method: 'POST',
      path: '/api/categories',
      failureMessage: 'Création de la catégorie impossible',
      payload: category.toJson(),
    );
    return ActivityCategoryAdmin.fromJson(
      Map<String, dynamic>.from(jsonDecode(body) as Map),
    );
  }

  @override
  Future<ActivityCategoryAdmin> updateAdminCategory(
    ActivityCategoryAdmin category,
  ) async {
    final body = await _sendRequest(
      method: 'PUT',
      path: '/api/categories/${Uri.encodeComponent(category.code)}',
      failureMessage: 'Modification de la catégorie impossible',
      payload: category.toJson(),
    );
    return ActivityCategoryAdmin.fromJson(
      Map<String, dynamic>.from(jsonDecode(body) as Map),
    );
  }

  @override
  Future<void> deleteAdminCategory(String code) async {
    await _sendRequest(
      method: 'DELETE',
      path: '/api/categories/${Uri.encodeComponent(code)}',
      failureMessage: 'Désactivation de la catégorie impossible',
    );
  }

  @override
  Future<List<CarbonFactorAdmin>> fetchAdminFactors() async {
    final body = await _sendRequest(
      method: 'GET',
      path: '/api/admin/carbon-factors',
      failureMessage: 'Chargement des facteurs carbone impossible',
    );
    return (jsonDecode(body) as List<dynamic>)
        .map(
          (item) => CarbonFactorAdmin.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  @override
  Future<CarbonFactorAdmin> createAdminFactor(CarbonFactorAdmin factor) async {
    final body = await _sendRequest(
      method: 'POST',
      path: '/api/carbon-factors',
      failureMessage: 'Création du facteur carbone impossible',
      payload: factor.toJson(),
    );
    return CarbonFactorAdmin.fromJson(
      Map<String, dynamic>.from(jsonDecode(body) as Map),
    );
  }

  @override
  Future<CarbonFactorAdmin> updateAdminFactor(CarbonFactorAdmin factor) async {
    final body = await _sendRequest(
      method: 'PUT',
      path: '/api/carbon-factors/${factor.id}',
      failureMessage: 'Modification du facteur carbone impossible',
      payload: factor.toJson(),
    );
    return CarbonFactorAdmin.fromJson(
      Map<String, dynamic>.from(jsonDecode(body) as Map),
    );
  }

  @override
  Future<void> deleteAdminFactor(int id) async {
    await _sendRequest(
      method: 'DELETE',
      path: '/api/carbon-factors/$id',
      failureMessage: 'Désactivation du facteur carbone impossible',
    );
  }

  @override
  Future<List<CarbonChallenge>> fetchAdminChallenges() async {
    final body = await _sendRequest(
      method: 'GET',
      path: '/api/admin/challenges',
      failureMessage: 'Chargement des défis impossible',
    );
    return (jsonDecode(body) as List<dynamic>)
        .map(
          (item) =>
              CarbonChallenge.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  @override
  Future<CarbonChallenge> createAdminChallenge(
    CarbonChallenge challenge,
  ) async {
    final body = await _sendRequest(
      method: 'POST',
      path: '/api/challenges',
      failureMessage: 'Création du défi impossible',
      payload: _challengePayload(challenge),
    );
    return CarbonChallenge.fromJson(
      Map<String, dynamic>.from(jsonDecode(body) as Map),
    );
  }

  @override
  Future<CarbonChallenge> updateAdminChallenge(
    CarbonChallenge challenge,
  ) async {
    final body = await _sendRequest(
      method: 'PUT',
      path: '/api/challenges/${challenge.id}',
      failureMessage: 'Modification du défi impossible',
      payload: _challengePayload(challenge),
    );
    return CarbonChallenge.fromJson(
      Map<String, dynamic>.from(jsonDecode(body) as Map),
    );
  }

  @override
  Future<void> deleteAdminChallenge(int id) async {
    await _sendRequest(
      method: 'DELETE',
      path: '/api/challenges/$id',
      failureMessage: 'Désactivation du défi impossible',
    );
  }

  @override
  Future<List<AdminUserSummary>> fetchAdminUsers() async {
    final body = await _sendRequest(
      method: 'GET',
      path: '/api/admin/users',
      failureMessage: 'Chargement des utilisateurs impossible',
    );
    return (jsonDecode(body) as List<dynamic>)
        .map(
          (item) =>
              AdminUserSummary.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Map<String, Object> _activityPayload({
    required String category,
    required double amount,
    required String countryCode,
    required String channel,
    required String currency,
    String? clientRequestId,
  }) {
    return {
      'merchantCategory': category,
      'countryCode': countryCode,
      'channel': channel,
      'amount': amount,
      'currency': currency,
      if (clientRequestId != null) 'clientRequestId': clientRequestId,
    };
  }

  Map<String, Object> _challengePayload(CarbonChallenge challenge) => {
    'title': challenge.title,
    'description': challenge.description,
    'targetKgCo2e': challenge.targetKgCo2e,
    'startsOn': _dateOnly(challenge.startsOn),
    'endsOn': _dateOnly(challenge.endsOn),
    'active': challenge.active,
  };

  String _dateOnly(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> _tokenClaims() {
    final segments = accessToken.split('.');
    if (segments.length != 3) {
      throw const FormatException('Le format du jeton est invalide.');
    }
    final decoded = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(segments[1]))),
    );
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Les informations du jeton sont invalides.');
    }
    return decoded;
  }

  Future<String> _sendRequest({
    required String method,
    required String path,
    required String failureMessage,
    Object? payload,
  }) async {
    final client = http.Client();
    try {
      final uri = Uri.parse('$baseUrl$path');
      final request = http.Request(method, uri)
        ..headers[HttpHeaders.authorizationHeader] = 'Bearer $accessToken';
      if (payload != null) {
        request.headers[HttpHeaders.contentTypeHeader] = 'application/json';
        request.body = jsonEncode(payload);
      }

      late final http.Response response;
      try {
        final streamedResponse = await client.send(request);
        response = await http.Response.fromStream(streamedResponse);
      } on SocketException catch (error) {
        throw ApiConnectionException('API inaccessible : ${error.message}');
      } on http.ClientException catch (error) {
        throw ApiConnectionException('API inaccessible : ${error.message}');
      } on TimeoutException {
        throw const ApiConnectionException(
          'Délai de connexion à l’API dépassé.',
        );
      }
      final body = response.body;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          '$failureMessage (${response.statusCode}).',
          uri: uri,
        );
      }
      return body;
    } finally {
      client.close();
    }
  }
}
