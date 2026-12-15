import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';

import 'data/auth_api.dart';
import 'data/carbon_api.dart';
import 'features/auth/auth_gate.dart';
import 'features/dashboard/carbon_home_page.dart';

void main() {
  runApp(const GreenBankApp());
}

class GreenBankApp extends StatelessWidget {
  const GreenBankApp({
    super.key,
    this.repository,
    this.authRepository,
    this.tokenStore,
  });

  final CarbonActivityRepository? repository;
  final AuthRepository? authRepository;
  final TokenStore? tokenStore;

  static const _configuredApiBaseUrl = String.fromEnvironment(
    'CARBON_API_BASE_URL',
  );
  static String get _apiBaseUrl {
    if (_configuredApiBaseUrl.isNotEmpty) return _configuredApiBaseUrl;
    return defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8081'
        : 'http://localhost:8081';
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF176B4D);
    return MaterialApp(
      title: 'Green Bank Carbon',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          primary: green,
          surface: const Color(0xFFF7F9F6),
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F9F6),
        useMaterial3: true,
      ),
      home: _home(),
    );
  }

  Widget _home() {
    final tokenStore = this.tokenStore ?? SecureTokenStore();
    if (repository != null) {
      return CarbonHomePage(repository: repository!);
    }
    return AuthGate(
      baseUrl: _apiBaseUrl,
      tokenStore: tokenStore,
      authRepository:
          authRepository ??
          ApiAuthRepository(baseUrl: _apiBaseUrl, tokenStore: tokenStore),
    );
  }
}
