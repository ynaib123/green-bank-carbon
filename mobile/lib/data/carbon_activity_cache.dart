import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import '../models/carbon_activity.dart';

abstract interface class CarbonActivityCache {
  Future<List<CarbonActivity>> all();

  Future<CarbonActivity?> find(int id);

  Future<void> put(CarbonActivity activity);

  Future<void> delete(int id);

  Future<void> replaceRemote(List<CarbonActivity> activities);

  Future<void> mergeRemote(List<CarbonActivity> activities);

  Future<void> close();
}

class HiveCarbonActivityCache implements CarbonActivityCache {
  HiveCarbonActivityCache._(this._box);

  final Box<dynamic> _box;

  static Future<HiveCarbonActivityCache> openForUser(
    int userId, {
    SecureActivityCacheKeyStore keyStore = const SecureActivityCacheKeyStore(),
  }) async {
    if (userId <= 0) {
      throw ArgumentError.value(userId, 'userId', 'Must be positive.');
    }
    final key = await keyStore.readOrCreate(userId);
    final box = await Hive.openBox<dynamic>(
      'carbon-activities-$userId',
      encryptionCipher: HiveAesCipher(key),
    );
    return HiveCarbonActivityCache._(box);
  }

  @override
  Future<List<CarbonActivity>> all() async {
    return _box.values.map((value) {
      if (value is! Map) {
        throw const FormatException('Le cache contient une activité invalide.');
      }
      return CarbonActivity.fromJson(Map<String, dynamic>.from(value));
    }).toList();
  }

  @override
  Future<CarbonActivity?> find(int id) async {
    final value = _box.get(_key(id));
    if (value == null) return null;
    if (value is! Map) {
      throw const FormatException('Le cache contient une activité invalide.');
    }
    return CarbonActivity.fromJson(Map<String, dynamic>.from(value));
  }

  @override
  Future<void> put(CarbonActivity activity) =>
      _box.put(_key(activity.id), activity.toStorageJson());

  @override
  Future<void> delete(int id) => _box.delete(_key(id));

  @override
  Future<void> replaceRemote(List<CarbonActivity> activities) async {
    final current = await all();
    for (final activity in current) {
      if (activity.syncStatus == CarbonSyncStatus.synced) {
        await delete(activity.id);
      }
    }
    for (final activity in activities) {
      await put(activity.copyWith(syncStatus: CarbonSyncStatus.synced));
    }
  }

  @override
  Future<void> mergeRemote(List<CarbonActivity> activities) async {
    for (final activity in activities) {
      final existing = await find(activity.id);
      if (existing?.syncStatus != CarbonSyncStatus.pendingDelete) {
        await put(activity.copyWith(syncStatus: CarbonSyncStatus.synced));
      }
    }
  }

  @override
  Future<void> close() => _box.close();

  String _key(int id) => 'activity:$id';
}

class SecureActivityCacheKeyStore {
  const SecureActivityCacheKeyStore({
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  }) : _storage = storage;

  static const _keyPrefix = 'green_bank_activity_cache_key_';
  final FlutterSecureStorage _storage;

  Future<List<int>> readOrCreate(int userId) async {
    final storageKey = '$_keyPrefix$userId';
    final encoded = await _storage.read(key: storageKey);
    if (encoded != null) {
      final key = base64Url.decode(base64Url.normalize(encoded));
      if (key.length != 32) {
        throw const FormatException(
          'La clé de chiffrement du cache local est invalide.',
        );
      }
      return key;
    }

    final key = Hive.generateSecureKey();
    await _storage.write(key: storageKey, value: base64Url.encode(key));
    return key;
  }
}
