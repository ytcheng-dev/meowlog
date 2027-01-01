import 'package:async/async.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helper/sync_meta_helper.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/entity/sync_meta_entity.dart';

import 'package:meowlog/models/sync_meta.dart';

// 建立資料庫時由 beforeOpen 寫入的那一筆
const int existID = 1;
const int notExistID = 2;

// update 寫入的新值，與 SyncMetaHelper.seed 都不同
const String newEmail = 'new@example.com';
final DateTime newLastSyncedAt = DateTime.utc(2026, 10, 15, 10, 0);
final DateTime newLocalModifiedAt = DateTime.utc(2026, 10, 16, 11, 30);
const String newBackupID = 'newBackupID';

void main() {
  group('entity/sync_meta_entity', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    AppDatabase getDB() {
      return db;
    }

    testQuery(getDB);
    testWatchQuery(getDB);
    testUpdate(getDB);
  });
}



void testQuery(AppDatabase Function() getDB) {
  group('query', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);

      final SyncMeta? syncMeta = await entity.query(notExistID);

      expect(syncMeta, isNull);
    });

    test('一般查詢', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);

      final SyncMeta? syncMeta = await entity.query(existID);

      SyncMetaHelper.expectASyncMeta(syncMeta, syncMetaID: existID, googleAccountEmail: null, lastSyncedAt: null, localModifiedAt: null, lastBackupID: null);
    });
  });
}

void testWatchQuery(AppDatabase Function() getDB) {
  group('watchQuery', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);

      await expectLater(
        entity.watchQuery(notExistID),
        emits(isNull)
      );
    });

    test('一般監聽', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);

      final SyncMeta? syncMeta = await entity.watchQuery(existID).first;

      SyncMetaHelper.expectASyncMeta(syncMeta, syncMetaID: existID, googleAccountEmail: null, lastSyncedAt: null, localModifiedAt: null, lastBackupID: null);
    });

    test('監聽變更資料', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);

      final queue = StreamQueue(entity.watchQuery(existID));
      addTearDown(queue.cancel);
      SyncMetaHelper.expectASyncMeta(await queue.next, syncMetaID: existID, googleAccountEmail: null, lastSyncedAt: null, localModifiedAt: null, lastBackupID: null);

      await SyncMetaHelper.setSeedData(db, existID);
      final seed = SyncMetaHelper.seed;
      SyncMetaHelper.expectASyncMeta(await queue.next, syncMetaID: existID, googleAccountEmail: seed.googleAccountEmail, lastSyncedAt: seed.lastSyncedAt, localModifiedAt: seed.localModifiedAt, lastBackupID: seed.lastBackupID);
    });
  });
}

void testUpdate(AppDatabase Function() getDB) {
  group('update', () {
    test('不存在的 id', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);

      final int count = await entity.update(notExistID, googleAccountEmail: newEmail);

      expect(count, equals(0));

      // 存在的那一筆沒有被改到
      SyncMeta? syncMeta = await SyncMetaHelper.querySyncMeta(db, existID);
      SyncMetaHelper.expectASyncMeta(syncMeta, googleAccountEmail: null, lastSyncedAt: null, localModifiedAt: null, lastBackupID: null);
    });

    test('無任何更新內容', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);

      final int count = await entity.update(existID);

      expect(count, equals(0));
    });

    // 從全部是 null 開始，只寫入一個欄位，其他欄位維持 null

    test('googleAccountEmail', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);

      final int count = await entity.update(existID, googleAccountEmail: newEmail);

      expect(count, equals(1));

      SyncMeta? syncMeta = await SyncMetaHelper.querySyncMeta(db, existID);
      SyncMetaHelper.expectASyncMeta(syncMeta, googleAccountEmail: newEmail, lastSyncedAt: null, localModifiedAt: null, lastBackupID: null);
    });

    test('lastSyncedAt', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);

      final int count = await entity.update(existID, lastSyncedAt: newLastSyncedAt);

      expect(count, equals(1));

      SyncMeta? syncMeta = await SyncMetaHelper.querySyncMeta(db, existID);
      SyncMetaHelper.expectASyncMeta(syncMeta, googleAccountEmail: null, lastSyncedAt: newLastSyncedAt, localModifiedAt: null, lastBackupID: null);
    });

    test('localModifiedAt', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);

      final int count = await entity.update(existID, localModifiedAt: newLocalModifiedAt);

      expect(count, equals(1));

      SyncMeta? syncMeta = await SyncMetaHelper.querySyncMeta(db, existID);
      SyncMetaHelper.expectASyncMeta(syncMeta, googleAccountEmail: null, lastSyncedAt: null, localModifiedAt: newLocalModifiedAt, lastBackupID: null);
    });

    test('lastBackupID', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);

      final int count = await entity.update(existID, lastBackupID: newBackupID);

      expect(count, equals(1));

      SyncMeta? syncMeta = await SyncMetaHelper.querySyncMeta(db, existID);
      SyncMetaHelper.expectASyncMeta(syncMeta, googleAccountEmail: null, lastSyncedAt: null, localModifiedAt: null, lastBackupID: newBackupID);
    });

    // 先寫入 seed，只清除一個欄位，其他欄位維持 seed 的值

    test('clearGoogleAccountEmail', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);
      final seed = SyncMetaHelper.seed;

      await SyncMetaHelper.setSeedData(db, existID);

      final int count = await entity.update(existID, clearGoogleAccountEmail: true);

      expect(count, equals(1));

      SyncMeta? syncMeta = await SyncMetaHelper.querySyncMeta(db, existID);
      SyncMetaHelper.expectASyncMeta(syncMeta, googleAccountEmail: null, lastSyncedAt: seed.lastSyncedAt, localModifiedAt: seed.localModifiedAt, lastBackupID: seed.lastBackupID);
    });

    test('clearLastSyncedAt', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);
      final seed = SyncMetaHelper.seed;

      await SyncMetaHelper.setSeedData(db, existID);

      final int count = await entity.update(existID, clearLastSyncedAt: true);

      expect(count, equals(1));

      SyncMeta? syncMeta = await SyncMetaHelper.querySyncMeta(db, existID);
      SyncMetaHelper.expectASyncMeta(syncMeta, googleAccountEmail: seed.googleAccountEmail, lastSyncedAt: null, localModifiedAt: seed.localModifiedAt, lastBackupID: seed.lastBackupID);
    });

    test('clearLocalModifiedAt', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);
      final seed = SyncMetaHelper.seed;

      await SyncMetaHelper.setSeedData(db, existID);

      final int count = await entity.update(existID, clearLocalModifiedAt: true);

      expect(count, equals(1));

      SyncMeta? syncMeta = await SyncMetaHelper.querySyncMeta(db, existID);
      SyncMetaHelper.expectASyncMeta(syncMeta, googleAccountEmail: seed.googleAccountEmail, lastSyncedAt: seed.lastSyncedAt, localModifiedAt: null, lastBackupID: seed.lastBackupID);
    });

    test('clearLastBackupID', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);
      final seed = SyncMetaHelper.seed;

      await SyncMetaHelper.setSeedData(db, existID);

      final int count = await entity.update(existID, clearLastBackupID: true);

      expect(count, equals(1));

      SyncMeta? syncMeta = await SyncMetaHelper.querySyncMeta(db, existID);
      SyncMetaHelper.expectASyncMeta(syncMeta, googleAccountEmail: seed.googleAccountEmail, lastSyncedAt: seed.lastSyncedAt, localModifiedAt: seed.localModifiedAt, lastBackupID: null);
    });

    // 先寫入 seed，同時給新值與 clearXxx，以新值為準，其他欄位維持 seed 的值

    test('googleAccountEmail vs clearGoogleAccountEmail', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);
      final seed = SyncMetaHelper.seed;

      await SyncMetaHelper.setSeedData(db, existID);

      final int count = await entity.update(existID, googleAccountEmail: newEmail, clearGoogleAccountEmail: true);

      expect(count, equals(1));

      SyncMeta? syncMeta = await SyncMetaHelper.querySyncMeta(db, existID);
      SyncMetaHelper.expectASyncMeta(syncMeta, googleAccountEmail: newEmail, lastSyncedAt: seed.lastSyncedAt, localModifiedAt: seed.localModifiedAt, lastBackupID: seed.lastBackupID);
    });

    test('lastSyncedAt vs clearLastSyncedAt', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);
      final seed = SyncMetaHelper.seed;

      await SyncMetaHelper.setSeedData(db, existID);

      final int count = await entity.update(existID, lastSyncedAt: newLastSyncedAt, clearLastSyncedAt: true);

      expect(count, equals(1));

      SyncMeta? syncMeta = await SyncMetaHelper.querySyncMeta(db, existID);
      SyncMetaHelper.expectASyncMeta(syncMeta, googleAccountEmail: seed.googleAccountEmail, lastSyncedAt: newLastSyncedAt, localModifiedAt: seed.localModifiedAt, lastBackupID: seed.lastBackupID);
    });

    test('localModifiedAt vs clearLocalModifiedAt', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);
      final seed = SyncMetaHelper.seed;

      await SyncMetaHelper.setSeedData(db, existID);

      final int count = await entity.update(existID, localModifiedAt: newLocalModifiedAt, clearLocalModifiedAt: true);

      expect(count, equals(1));

      SyncMeta? syncMeta = await SyncMetaHelper.querySyncMeta(db, existID);
      SyncMetaHelper.expectASyncMeta(syncMeta, googleAccountEmail: seed.googleAccountEmail, lastSyncedAt: seed.lastSyncedAt, localModifiedAt: newLocalModifiedAt, lastBackupID: seed.lastBackupID);
    });

    test('lastBackupID vs clearLastBackupID', () async {
      final AppDatabase db = getDB();
      final SyncMetaEntity entity = SyncMetaEntity(db);
      final seed = SyncMetaHelper.seed;

      await SyncMetaHelper.setSeedData(db, existID);

      final int count = await entity.update(existID, lastBackupID: newBackupID, clearLastBackupID: true);

      expect(count, equals(1));

      SyncMeta? syncMeta = await SyncMetaHelper.querySyncMeta(db, existID);
      SyncMetaHelper.expectASyncMeta(syncMeta, googleAccountEmail: seed.googleAccountEmail, lastSyncedAt: seed.lastSyncedAt, localModifiedAt: seed.localModifiedAt, lastBackupID: newBackupID);
    });
  });
}
