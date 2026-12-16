import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'data/auth_api.dart';
import 'data/carbon_api.dart';
import 'features/admin/admin_page.dart';
import 'features/auth/auth_gate.dart';
import 'features/dashboard/carbon_home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  runApp(const GreenBankApp());
}

class GreenBankApp extends StatefulWidget {
  const GreenBankApp({
    super.key,
    this.repository,
    this.adminRepository,
    this.authRepository,
    this.tokenStore,
  });

  final CarbonActivityRepository? repository;
  final CarbonAdminRepository? adminRepository;
  final AuthRepository? authRepository;
  final TokenStore? tokenStore;

  @override
  State<GreenBankApp> createState() => _GreenBankAppState();

  static const _configuredApiBaseUrl = String.fromEnvironment(
    'CARBON_API_BASE_URL',
  );
  static String get _apiBaseUrl {
    if (_configuredApiBaseUrl.isNotEmpty) return _configuredApiBaseUrl;
    return defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8081'
        : 'http://localhost:8081';
  }
}

class _GreenBankAppState extends State<GreenBankApp> {
  late final GoRouter _router = GoRouter(
    initialLocation: '/app?tab=dashboard',
    routes: [
      GoRoute(name: 'app', path: '/app', builder: (context, state) => _home()),
      GoRoute(
        name: 'admin',
        path: '/admin',
        builder: (context, state) => _home(),
      ),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF0F6B4E);
    const canvas = Color(0xFFF4F7F5);
    return MaterialApp.router(
      title: 'Green Bank Carbon',
      routerConfig: _router,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          primary: green,
          secondary: const Color(0xFFB87933),
          surface: canvas,
          error: const Color(0xFFB54747),
        ),
        scaffoldBackgroundColor: canvas,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: canvas,
          foregroundColor: Color(0xFF1C2A22),
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFE7ECE6)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: canvas,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE1E7E0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: green, width: 1.5),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(44, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFE3EEE7),
          elevation: 8,
          labelTextStyle: WidgetStatePropertyAll(
            const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  Widget _home() {
    final tokenStore = widget.tokenStore ?? SecureTokenStore();
    if (widget.repository != null) {
      if (widget.adminRepository?.canAdmin == true) {
        return AdminShellPage(repository: widget.adminRepository!);
      }
      return CarbonHomePage(repository: widget.repository!);
    }
    return AuthGate(
      baseUrl: GreenBankApp._apiBaseUrl,
      tokenStore: tokenStore,
      authRepository:
          widget.authRepository ??
          ApiAuthRepository(
            baseUrl: GreenBankApp._apiBaseUrl,
            tokenStore: tokenStore,
          ),
    );
  }
}
