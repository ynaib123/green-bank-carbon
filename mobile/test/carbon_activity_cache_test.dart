import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:greenbank_mobile/data/carbon_activity_cache.dart';
import 'package:greenbank_mobile/models/carbon_activity.dart';

void main() {
  late Directory directory;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('greenbank-cache-test-');
    Hive.init(directory.path);
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test('persists encrypted activities in a user-scoped cache', () async {
    final firstUser = await HiveCarbonActivityCache.openForUser(
      7,
      keyStore: _FixedCacheKeyStore(),
    );
    await firstUser.put(_activity(12));
    await firstUser.close();

    final secondUser = await HiveCarbonActivityCache.openForUser(
      8,
      keyStore: _FixedCacheKeyStore(),
    );
    expect(await secondUser.all(), isEmpty);
    await secondUser.close();

    final restored = await HiveCarbonActivityCache.openForUser(
      7,
      keyStore: _FixedCacheKeyStore(),
    );
    expect((await restored.find(12))?.category, 'GROCERIES');

    final hiveFiles = directory
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.hive'));
    final fileBytes = await Future.wait(
      hiveFiles.map((file) => file.readAsBytes()),
    );
    expect(
      fileBytes.any(
        (bytes) => String.fromCharCodes(bytes).contains('GROCERIES'),
      ),
      isFalse,
    );
  });
}

CarbonActivity _activity(int id) => CarbonActivity(
  id: id,
  category: 'GROCERIES',
  amount: 25,
  currency: 'MAD',
  carbonKg: 0.1,
  createdAt: DateTime(2026, 12, 15),
);

class _FixedCacheKeyStore extends SecureActivityCacheKeyStore {
  @override
  Future<List<int>> readOrCreate(int userId) async => List.filled(32, 7);
}
