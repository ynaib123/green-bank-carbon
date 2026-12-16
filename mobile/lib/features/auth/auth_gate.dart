import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/auth_api.dart';
import '../../data/carbon_api.dart';
import '../../data/offline_carbon_repository.dart';
import '../admin/admin_page.dart';
import '../dashboard/carbon_home_page.dart';
import 'auth_page.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.baseUrl,
    required this.authRepository,
    required this.tokenStore,
  });

  final String baseUrl;
  final AuthRepository authRepository;
  final TokenStore tokenStore;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? _token;
  CarbonApi? _carbonApi;
  OfflineCarbonRepository? _offlineRepository;
  bool _isLoading = true;
  String? _error;

  @override
  void dispose() {
    final repository = _offlineRepository;
    if (repository != null) unawaited(repository.close());
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final token = await widget.tokenStore.read();
      if (token != null) {
        await _activateSession(token);
      }
      if (!mounted) return;
      setState(() {
        _token = token;
        _isLoading = false;
        _error = null;
      });
      if (token != null) {
        _syncRouteForRole();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Impossible de restaurer la session : $error';
      });
    }
  }

  Future<void> _signedIn() async {
    final token = await widget.tokenStore.read();
    if (token == null) {
      throw StateError('Aucun jeton n’a été enregistré après la connexion.');
    }
    await _activateSession(token);
    if (!mounted) return;
    setState(() {
      _token = token;
      _error = null;
    });
    _syncRouteForRole();
  }

  void _syncRouteForRole() {
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final isAdmin = _carbonApi?.canAdmin == true;
    final currentPath = GoRouterState.of(context).uri.path;
    if (isAdmin && currentPath != '/admin') {
      router.goNamed('admin');
    } else if (!isAdmin && currentPath == '/admin') {
      router.goNamed('app', queryParameters: {'tab': 'dashboard'});
    }
  }

  Future<void> _signedOut() async {
    await widget.authRepository.logout();
    await _offlineRepository?.close();
    if (!mounted) return;
    setState(() {
      _token = null;
      _carbonApi = null;
      _offlineRepository = null;
    });
  }

  Future<void> _activateSession(String token) async {
    await _offlineRepository?.close();
    final api = CarbonApi(baseUrl: widget.baseUrl, accessToken: token);
    final repository = await OfflineCarbonRepository.open(api: api);
    if (!mounted) {
      await repository.close();
      return;
    }
    _carbonApi = api;
    _offlineRepository = repository;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _restoreSession,
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (_token == null) {
      return AuthPage(
        repository: widget.authRepository,
        onAuthenticated: _signedIn,
      );
    }
    if (_carbonApi?.canAdmin == true) {
      return AdminShellPage(
        repository: _carbonApi!,
        onLogout: _signedOut,
      );
    }
    return CarbonHomePage(
      repository: _offlineRepository!,
      onLogout: _signedOut,
    );
  }
}
