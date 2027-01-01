import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/models/sync_meta.dart';

typedef SyncMetaSeed = ({String googleAccountEmail, DateTime lastSyncedAt, DateTime localModifiedAt, String lastBackupID});

abstract final class SyncMetaHelper {
  // 4 個欄位都有值；lastSyncedAt 與 localModifiedAt 用不同的時間，欄位對應錯時才分得出來
  static final SyncMetaSeed seed = (
    googleAccountEmail: 'seed@example.com',
    lastSyncedAt: DateTime.utc(2026, 10, 1, 8, 30),
    localModifiedAt: DateTime.utc(2026, 10, 2, 9, 45),
    lastBackupID: 'seedBackupID',
  );

  static Future<SyncMeta?> querySyncMeta(AppDatabase db, int syncMetaID) {
    return (db.select(db.syncMetas)..where((row) => row.syncMetaID.equals(syncMetaID))).getSingleOrNull();
  }

  static Future<void> updateSyncMeta(AppDatabase db, int syncMetaID, {String? googleAccountEmail, DateTime? lastSyncedAt, DateTime? localModifiedAt, String? lastBackupID}) {
    SyncMetasCompanion data = SyncMetasCompanion(
                                googleAccountEmail: Value.absentIfNull(googleAccountEmail),
                                lastSyncedAt: Value.absentIfNull(lastSyncedAt),
                                localModifiedAt: Value.absentIfNull(localModifiedAt),
                                lastBackupID: Value.absentIfNull(lastBackupID)
                              );

    return (db.update(db.syncMetas)..where((row) => row.syncMetaID.equals(syncMetaID))).write(data);
  }

  // 用來測試「那一筆不存在」；正常情況下那一筆一定存在
  static Future<void> deleteSyncMeta(AppDatabase db, int syncMetaID) {
    return (db.delete(db.syncMetas)..where((row) => row.syncMetaID.equals(syncMetaID))).go();
  }

  // 把 seed 寫進指定的那一筆
  static Future<void> setSeedData(AppDatabase db, int syncMetaID) {
    return updateSyncMeta(db, syncMetaID,
                          googleAccountEmail: seed.googleAccountEmail,
                          lastSyncedAt: seed.lastSyncedAt,
                          localModifiedAt: seed.localModifiedAt,
                          lastBackupID: seed.lastBackupID);
  }

  // 4 個欄位一律比對，參數是 null 表示預期該欄位是 null
  static void expectASyncMeta(SyncMeta? res, {int? syncMetaID, required String? googleAccountEmail, required DateTime? lastSyncedAt, required DateTime? localModifiedAt, required String? lastBackupID}) {
    expect(res, isNotNull);

    if (res != null) {
      if (syncMetaID != null) {
        expect(res.syncMetaID, equals(syncMetaID));
      }

      expect(res.googleAccountEmail, equals(googleAccountEmail));
      expect(res.lastSyncedAt, equals(lastSyncedAt));
      expect(res.localModifiedAt, equals(localModifiedAt));
      expect(res.lastBackupID, equals(lastBackupID));
    }
  }
}
