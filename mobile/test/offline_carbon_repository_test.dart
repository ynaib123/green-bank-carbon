import 'package:flutter_test/flutter_test.dart';
import 'package:greenbank_mobile/data/carbon_activity_cache.dart';
import 'package:greenbank_mobile/data/carbon_api.dart';
import 'package:greenbank_mobile/data/offline_carbon_repository.dart';
import 'package:greenbank_mobile/models/carbon_activity.dart';
import 'package:greenbank_mobile/models/carbon_activity_page.dart';
import 'package:greenbank_mobile/models/carbon_challenge.dart';
import 'package:greenbank_mobile/models/carbon_dashboard_summary.dart';

void main() {
  late _FakeRemote remote;
  late _MemoryActivityCache cache;
  late OfflineCarbonRepository repository;

  setUp(() {
    remote = _FakeRemote();
    cache = _MemoryActivityCache();
    repository = OfflineCarbonRepository(
      remote: remote,
      cache: cache,
      userId: 7,
    );
  });

  tearDown(() async {
    await repository.close();
  });

  test(
    'stores an offline creation and syncs it once with the same request id',
    () async {
      remote.isOffline = true;

      final queued = await repository.createActivity(
        category: 'GROCERIES',
        amount: 42.5,
      );
      expect(queued.syncStatus, CarbonSyncStatus.pendingCreate);
      expect(repository.pendingSyncCount, 1);
      expect(queued.carbonKg, 0);

      remote.isOffline = false;
      await repository.syncPending();

      expect(repository.pendingSyncCount, 0);
      expect(remote.createRequestIds, hasLength(2));
      expect(remote.createRequestIds.first, remote.createRequestIds.last);
      final saved = await cache.all();
      expect(saved, hasLength(1));
      expect(saved.single.id, 100);
      expect(saved.single.syncStatus, CarbonSyncStatus.synced);
    },
  );

  test('serves cached activity when the API is unreachable', () async {
    await cache.put(_activity(12));
    remote.isOffline = true;

    final activities = await repository.fetchActivities();

    expect(repository.isOffline, isTrue);
    expect(activities.single.id, 12);
  });

  test('filters and paginates cached activities while offline', () async {
    await cache.put(_activity(12));
    await cache.put(
      CarbonActivity(
        id: 13,
        category: 'GROCERIES',
        amount: 25,
        currency: 'MAD',
        carbonKg: 0.1,
        createdAt: DateTime(2026, 12, 16),
      ),
    );
    remote.isOffline = true;

    final page = await repository.fetchActivityPage(
      page: 0,
      size: 1,
      category: 'GROCERIES',
      search: 'mad',
    );

    expect(page.items.map((activity) => activity.id), [13]);
    expect(page.totalElements, 1);
    expect(page.totalPages, 1);
    expect(repository.isOffline, isTrue);
  });

  test('closes its local cache when the repository closes', () async {
    await repository.close();

    expect(cache.closed, isTrue);
  });

  test(
    'queues offline updates and deletes until connectivity returns',
    () async {
      await cache.put(_activity(12));
      remote.isOffline = true;

      final updated = await repository.updateActivity(
        activity: _activity(12),
        category: 'GROCERIES',
        amount: 50,
      );
      expect(updated.syncStatus, CarbonSyncStatus.pendingUpdate);

      remote.isOffline = false;
      await repository.syncPending();
      expect(remote.updatedIds, [12]);
      expect((await cache.find(12))?.syncStatus, CarbonSyncStatus.synced);

      remote.isOffline = true;
      await repository.deleteActivity(12);
      expect(
        (await cache.find(12))?.syncStatus,
        CarbonSyncStatus.pendingDelete,
      );

      remote.isOffline = false;
      await repository.syncPending();
      expect(remote.deletedIds, [12]);
      expect(await cache.find(12), isNull);
    },
  );
}

CarbonActivity _activity(int id) => CarbonActivity(
  id: id,
  category: 'TRANSPORT',
  amount: 25,
  currency: 'MAD',
  carbonKg: 0.1,
  createdAt: DateTime(2026, 12, 15),
);

class _MemoryActivityCache implements CarbonActivityCache {
  final Map<int, CarbonActivity> _items = {};
  bool closed = false;

  @override
  Future<List<CarbonActivity>> all() async => _items.values.toList();

  @override
  Future<CarbonActivity?> find(int id) async => _items[id];

  @override
  Future<void> put(CarbonActivity activity) async {
    _items[activity.id] = activity;
  }

  @override
  Future<void> delete(int id) async {
    _items.remove(id);
  }

  @override
  Future<void> replaceRemote(List<CarbonActivity> activities) async {
    _items.removeWhere(
      (_, activity) => activity.syncStatus == CarbonSyncStatus.synced,
    );
    for (final activity in activities) {
      await put(activity.copyWith(syncStatus: CarbonSyncStatus.synced));
    }
  }

  @override
  Future<void> mergeRemote(List<CarbonActivity> activities) async {
    for (final activity in activities) {
      await put(activity.copyWith(syncStatus: CarbonSyncStatus.synced));
    }
  }

  @override
  Future<void> close() async {
    closed = true;
  }
}

class _FakeRemote implements CarbonActivityRepository {
  bool isOffline = false;
  final createRequestIds = <String?>[];
  final updatedIds = <int>[];
  final deletedIds = <int>[];

  void _requireOnline() {
    if (isOffline) {
      throw const ApiConnectionException('offline');
    }
  }

  @override
  Future<List<CarbonActivity>> fetchActivities() async {
    _requireOnline();
    return [];
  }

  @override
  Future<CarbonActivityPage> fetchActivityPage({
    required int page,
    required int size,
    String category = '',
    String search = '',
  }) async {
    _requireOnline();
    return const CarbonActivityPage(
      items: [],
      page: 0,
      size: 20,
      totalElements: 0,
      totalPages: 0,
    );
  }

  @override
  Future<CarbonDashboardSummary> fetchDashboard() async {
    _requireOnline();
    return const CarbonDashboardSummary(totalCarbonKgCo2e: 0, activityCount: 0);
  }

  @override
  Future<CarbonActivity> createActivity({
    required String category,
    required double amount,
    String? clientRequestId,
  }) async {
    createRequestIds.add(clientRequestId);
    _requireOnline();
    return CarbonActivity(
      id: 100,
      category: category,
      amount: amount,
      currency: 'MAD',
      carbonKg: 0.2,
      createdAt: DateTime(2026, 12, 15),
      clientRequestId: clientRequestId,
    );
  }

  @override
  Future<CarbonActivity> updateActivity({
    required CarbonActivity activity,
    required String category,
    required double amount,
  }) async {
    _requireOnline();
    updatedIds.add(activity.id);
    return activity.copyWith(
      category: category,
      amount: amount,
      syncStatus: CarbonSyncStatus.synced,
    );
  }

  @override
  Future<void> deleteActivity(int id) async {
    _requireOnline();
    deletedIds.add(id);
  }

  @override
  Future<List<CarbonChallenge>> fetchChallenges() async => [];

  @override
  Future<List<CarbonChallengeProgress>> fetchMyChallengeProgress() async => [];

  @override
  Future<CarbonChallengeProgress> joinChallenge(int challengeId) async =>
      throw UnimplementedError();
}
