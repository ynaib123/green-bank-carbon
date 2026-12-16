import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../models/carbon_activity.dart';
import '../models/carbon_activity_page.dart';
import '../models/carbon_challenge.dart';
import '../models/carbon_dashboard_summary.dart';
import 'carbon_activity_cache.dart';
import 'carbon_api.dart';

abstract interface class OfflineSyncStatus implements Listenable {
  bool get isOffline;

  int get pendingSyncCount;

  String? get lastSyncError;

  Future<void> syncPending();
}

class OfflineCarbonRepository extends ChangeNotifier
    implements CarbonActivityRepository, OfflineSyncStatus {
  OfflineCarbonRepository({
    required CarbonActivityRepository remote,
    required CarbonActivityCache cache,
    required this.userId,
    Connectivity? connectivity,
  }) : _remote = remote,
       _cache = cache {
    if (connectivity != null) {
      _connectivitySubscription = connectivity.onConnectivityChanged.listen(
        (results) {
          if (results.any((result) => result != ConnectivityResult.none)) {
            unawaited(_syncFromConnectivity());
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          _setError('État du réseau indisponible : $error');
        },
      );
    }
  }

  final CarbonActivityRepository _remote;
  final CarbonActivityCache _cache;
  final int userId;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _isOffline = false;
  bool _isSyncing = false;
  bool _isClosed = false;
  int _pendingSyncCount = 0;
  String? _lastSyncError;

  static Future<OfflineCarbonRepository> open({
    required CarbonApi api,
    Connectivity? connectivity,
  }) async {
    final cache = await HiveCarbonActivityCache.openForUser(api.userId);
    return OfflineCarbonRepository(
      remote: api,
      cache: cache,
      userId: api.userId,
      connectivity: connectivity ?? Connectivity(),
    );
  }

  @override
  bool get isOffline => _isOffline;

  @override
  int get pendingSyncCount => _pendingSyncCount;

  @override
  String? get lastSyncError => _lastSyncError;

  @override
  Future<List<CarbonActivity>> fetchActivities() async {
    await syncPending();
    try {
      final activities = await _remote.fetchActivities();
      await _cache.replaceRemote(activities);
      _setOnline();
      final cached = await _cache.all();
      await _refreshPendingCount();
      return _visibleActivities(cached);
    } on ApiConnectionException {
      _setOffline();
      final cached = await _cache.all();
      await _refreshPendingCount();
      return _visibleActivities(cached);
    }
  }

  @override
  Future<CarbonActivityPage> fetchActivityPage({
    required int page,
    required int size,
    String category = '',
    String search = '',
  }) async {
    if (page < 0 || size < 1 || size > 100) {
      throw ArgumentError('Invalid activity page values.');
    }
    await syncPending();
    try {
      final result = await _remote.fetchActivityPage(
        page: page,
        size: size,
        category: category,
        search: search,
      );
      await _cache.mergeRemote(result.items);
      _setOnline();
      await _refreshPendingCount();
      return result;
    } on ApiConnectionException {
      _setOffline();
      final normalizedCategory = category.trim().toLowerCase();
      final normalizedSearch = search.trim().toLowerCase();
      final filtered =
          (await _cache.all())
              .where(
                (activity) =>
                    activity.syncStatus != CarbonSyncStatus.pendingDelete &&
                    (normalizedCategory.isEmpty ||
                        activity.category.toLowerCase().contains(
                          normalizedCategory,
                        )) &&
                    (normalizedSearch.isEmpty ||
                        activity.category.toLowerCase().contains(
                          normalizedSearch,
                        ) ||
                        activity.countryCode.toLowerCase().contains(
                          normalizedSearch,
                        ) ||
                        activity.channel.toLowerCase().contains(
                          normalizedSearch,
                        ) ||
                        activity.currency.toLowerCase().contains(
                          normalizedSearch,
                        )),
              )
              .toList()
            ..sort((left, right) => right.createdAt.compareTo(left.createdAt));
      final start = page * size;
      final end = min(start + size, filtered.length);
      final totalPages = (filtered.length / size).ceil();
      await _refreshPendingCount();
      return CarbonActivityPage(
        items: start >= filtered.length
            ? const []
            : filtered.sublist(start, end),
        page: page,
        size: size,
        totalElements: filtered.length,
        totalPages: totalPages,
      );
    }
  }

  @override
  Future<CarbonDashboardSummary> fetchDashboard() async {
    try {
      final summary = await _remote.fetchDashboard();
      _setOnline();
      return summary;
    } on ApiConnectionException {
      _setOffline();
      return _dashboardFromCache(await _cache.all());
    }
  }

  @override
  Future<CarbonActivity> createActivity({
    required String category,
    required double amount,
    String? clientRequestId,
  }) async {
    final requestId = clientRequestId ?? _newClientRequestId();
    try {
      final created = await _remote.createActivity(
        category: category,
        amount: amount,
        clientRequestId: requestId,
      );
      final saved = created.copyWith(
        clientRequestId: requestId,
        syncStatus: CarbonSyncStatus.synced,
      );
      await _cache.put(saved);
      _setOnline();
      return saved;
    } on ApiConnectionException {
      final local = CarbonActivity(
        id: await _newLocalId(),
        category: category,
        amount: amount,
        currency: 'MAD',
        carbonKg: 0,
        createdAt: DateTime.now(),
        clientRequestId: requestId,
        syncStatus: CarbonSyncStatus.pendingCreate,
      );
      await _cache.put(local);
      _setOffline();
      await _refreshPendingCount();
      return local;
    }
  }

  @override
  Future<CarbonActivity> updateActivity({
    required CarbonActivity activity,
    required String category,
    required double amount,
  }) async {
    final cached = await _cache.find(activity.id);
    if (activity.id < 0 ||
        cached?.syncStatus == CarbonSyncStatus.pendingCreate) {
      final pending = activity.copyWith(
        category: category,
        amount: amount,
        carbonKg: 0,
        syncStatus: CarbonSyncStatus.pendingCreate,
      );
      await _cache.put(pending);
      await _refreshPendingCount();
      return pending;
    }

    try {
      final updated = await _remote.updateActivity(
        activity: activity,
        category: category,
        amount: amount,
      );
      final saved = updated.copyWith(syncStatus: CarbonSyncStatus.synced);
      await _cache.put(saved);
      _setOnline();
      return saved;
    } on ApiConnectionException {
      final pending = activity.copyWith(
        category: category,
        amount: amount,
        syncStatus: CarbonSyncStatus.pendingUpdate,
      );
      await _cache.put(pending);
      _setOffline();
      await _refreshPendingCount();
      return pending;
    }
  }

  @override
  Future<void> deleteActivity(int id) async {
    final cached = await _cache.find(id);
    if (id < 0 || cached?.syncStatus == CarbonSyncStatus.pendingCreate) {
      await _cache.delete(id);
      await _refreshPendingCount();
      return;
    }

    final activity = cached;
    if (activity == null) {
      await _remote.deleteActivity(id);
      return;
    }
    try {
      await _remote.deleteActivity(id);
      await _cache.delete(id);
      _setOnline();
    } on ApiConnectionException {
      await _cache.put(
        activity.copyWith(syncStatus: CarbonSyncStatus.pendingDelete),
      );
      _setOffline();
      _refreshPendingCount();
    }
  }

  @override
  Future<List<CarbonChallenge>> fetchChallenges() => _remote.fetchChallenges();

  @override
  Future<List<CarbonChallengeProgress>> fetchMyChallengeProgress() =>
      _remote.fetchMyChallengeProgress();

  @override
  Future<CarbonChallengeProgress> joinChallenge(int challengeId) =>
      _remote.joinChallenge(challengeId);

  @override
  Future<void> syncPending() async {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      final queued =
          (await _cache.all())
              .where(
                (activity) => activity.syncStatus != CarbonSyncStatus.synced,
              )
              .toList()
            ..sort((left, right) => left.createdAt.compareTo(right.createdAt));
      for (final activity in queued) {
        try {
          switch (activity.syncStatus) {
            case CarbonSyncStatus.synced:
              break;
            case CarbonSyncStatus.pendingCreate:
              final requestId = activity.clientRequestId;
              if (requestId == null || requestId.isEmpty) {
                throw StateError(
                  'Une activité hors-ligne ne possède pas d’identifiant de synchronisation.',
                );
              }
              final created = await _remote.createActivity(
                category: activity.category,
                amount: activity.amount,
                clientRequestId: requestId,
              );
              await _cache.delete(activity.id);
              await _cache.put(
                created.copyWith(
                  clientRequestId: requestId,
                  syncStatus: CarbonSyncStatus.synced,
                ),
              );
              break;
            case CarbonSyncStatus.pendingUpdate:
              final updated = await _remote.updateActivity(
                activity: activity,
                category: activity.category,
                amount: activity.amount,
              );
              await _cache.put(
                updated.copyWith(syncStatus: CarbonSyncStatus.synced),
              );
              break;
            case CarbonSyncStatus.pendingDelete:
              await _remote.deleteActivity(activity.id);
              await _cache.delete(activity.id);
              break;
          }
        } on ApiConnectionException {
          _setOffline();
          await _refreshPendingCount();
          return;
        }
      }
      _setOnline();
      await _refreshPendingCount();
    } on HttpException catch (error) {
      _setError(error.message);
      rethrow;
    } on FormatException catch (error) {
      _setError(error.message);
      rethrow;
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _syncFromConnectivity() async {
    try {
      await syncPending();
    } on HttpException {
      // The visible sync status retains the API error for the user.
    } on FormatException {
      // The visible sync status retains the API error for the user.
    } on StateError catch (error) {
      _setError(error.message);
    }
  }

  Future<int> _newLocalId() async {
    final random = Random();
    while (true) {
      final id =
          -(DateTime.now().microsecondsSinceEpoch + random.nextInt(1 << 20));
      if (await _cache.find(id) == null) return id;
    }
  }

  String _newClientRequestId() =>
      '$userId-${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(0x7fffffff)}';

  List<CarbonActivity> _visibleActivities(List<CarbonActivity> activities) =>
      activities
          .where(
            (activity) => activity.syncStatus != CarbonSyncStatus.pendingDelete,
          )
          .toList()
        ..sort((left, right) => right.createdAt.compareTo(left.createdAt));

  CarbonDashboardSummary _dashboardFromCache(List<CarbonActivity> activities) {
    final now = DateTime.now();
    final month = activities.where((activity) {
      return activity.syncStatus == CarbonSyncStatus.synced &&
          activity.createdAt.year == now.year &&
          activity.createdAt.month == now.month;
    });
    final totals = <String, double>{};
    var total = 0.0;
    var count = 0;
    for (final activity in month) {
      count++;
      total += activity.carbonKg;
      totals.update(
        activity.category,
        (value) => value + activity.carbonKg,
        ifAbsent: () => activity.carbonKg,
      );
    }
    return CarbonDashboardSummary(
      totalCarbonKgCo2e: total,
      activityCount: count,
      byCategory: totals.entries
          .map(
            (entry) => CategoryCarbonEmission(
              category: entry.key,
              carbonKgCo2e: entry.value,
            ),
          )
          .toList(),
    );
  }

  void _setOffline() {
    final changed = !_isOffline || _lastSyncError != null;
    _isOffline = true;
    _lastSyncError = null;
    if (changed) notifyListeners();
  }

  void _setOnline() {
    final changed = _isOffline || _lastSyncError != null;
    _isOffline = false;
    _lastSyncError = null;
    if (changed) notifyListeners();
  }

  void _setError(String message) {
    _lastSyncError = message;
    notifyListeners();
  }

  Future<void> _refreshPendingCount() async {
    final count = (await _cache.all())
        .where((activity) => activity.syncStatus != CarbonSyncStatus.synced)
        .length;
    if (_pendingSyncCount != count) {
      _pendingSyncCount = count;
      notifyListeners();
    }
  }

  Future<void> close() async {
    if (_isClosed) return;
    await _connectivitySubscription?.cancel();
    await _cache.close();
    _isClosed = true;
    dispose();
  }
}
