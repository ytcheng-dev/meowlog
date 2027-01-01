import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/models/sync_meta.dart';

void main() {
  group('db/sync_metas', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      // beforeOpen 建立資料庫時會寫入 syncMetas 的一筆，先清空，讓測試在空的表上驗證表的定義
      await db.delete(db.syncMetas).go();
    });

    tearDown(() async {
      await db.close();
    });

    AppDatabase getDB() {
      return db;
    }

    testPrimaryKey(getDB);
    testGoogleAccountEmail(getDB);
    testLastSyncedAt(getDB);
    testLocalModifiedAt(getDB);
    testLastBackupID(getDB);
  });
}

Future<SyncMeta> getSyncMeta(AppDatabase db, int syncMetaID) {
  return (db.select(db.syncMetas)..where((row) => row.syncMetaID.equals(syncMetaID))).getSingle();
}

void testPrimaryKey(AppDatabase Function() getDB) {
  test('default syncMetaID = 1', () async {
    AppDatabase db = getDB();

    await db.into(db.syncMetas).insert(SyncMetasCompanion.insert());
    SyncMeta syncMeta = await getSyncMeta(db, 1);

    expect(syncMeta.syncMetaID, equals(1));
  });

  test('second row with default values rejected', () async {
    AppDatabase db = getDB();

    await db.customStatement('INSERT INTO syncMetas DEFAULT VALUES');

    await expectLater(
      () async {
        return db.customStatement('INSERT INTO syncMetas DEFAULT VALUES');
      },
      throwsA(
        isA<SqliteException>().having((e) => e.message, 'message', contains('CHECK'))
      )
    );
  });

  test('second row with syncMetaID = 1 rejected', () async {
    AppDatabase db = getDB();

    await db.customStatement('INSERT INTO syncMetas DEFAULT VALUES');

    await expectLater(
      () async {
        return db.customStatement('INSERT INTO syncMetas (syncMetaID) VALUES (?)', [1]);
      },
      throwsA(
        isA<SqliteException>().having((e) => e.message, 'message', contains('UNIQUE'))
      )
    );
  });

  test('recreate after delete gets syncMetaID = 1', () async {
    AppDatabase db = getDB();

    await db.into(db.syncMetas).insert(SyncMetasCompanion.insert());
    await db.delete(db.syncMetas).go();
    await db.into(db.syncMetas).insert(SyncMetasCompanion.insert());

    List<SyncMeta> rows = await db.select(db.syncMetas).get();

    expect(rows.length, equals(1));
    expect(rows.first.syncMetaID, equals(1));
  });

  for (final value in [0, 2]) {
    test('illegal syncMetaID: $value', () async {
      AppDatabase db = getDB();

      await expectLater(
        () async {
          return db.customStatement('INSERT INTO syncMetas (syncMetaID) VALUES (?)', [value]);
        },
        throwsA(
          isA<SqliteException>().having((e) => e.message, 'message', contains('CHECK'))
        )
      );
    });
  }
}

void testGoogleAccountEmail(AppDatabase Function() getDB) {
  test('set googleAccountEmail', () async {
    AppDatabase db = getDB();

    const googleAccountEmail = 'test@example.com';

    await db.into(db.syncMetas).insert(SyncMetasCompanion.insert(googleAccountEmail: Value(googleAccountEmail)));
    SyncMeta syncMeta = await getSyncMeta(db, 1);

    expect(syncMeta.googleAccountEmail, equals(googleAccountEmail));
  });

  test('googleAccountEmail null', () async {
    AppDatabase db = getDB();

    await db.into(db.syncMetas).insert(SyncMetasCompanion.insert(googleAccountEmail: Value(null)));
    SyncMeta syncMeta = await getSyncMeta(db, 1);

    expect(syncMeta.googleAccountEmail, isNull);
  });
}

void testLastSyncedAt(AppDatabase Function() getDB) {
  test('set lastSyncedAt (UTC)', () async {
    AppDatabase db = getDB();

    final DateTime lastSyncedAt = DateTime.utc(2026, 1, 5, 10, 30);

    await db.into(db.syncMetas).insert(SyncMetasCompanion.insert(lastSyncedAt: Value(lastSyncedAt)));
    SyncMeta syncMeta = await getSyncMeta(db, 1);

    expect(syncMeta.lastSyncedAt, equals(lastSyncedAt));
    expect(syncMeta.lastSyncedAt!.isUtc, isTrue);
  });

  test('check lastSyncedAt format in db', () async {
    AppDatabase db = getDB();

    final DateTime lastSyncedAt = DateTime.utc(2026, 1, 5, 10, 30);

    await db.into(db.syncMetas).insert(SyncMetasCompanion.insert(lastSyncedAt: Value(lastSyncedAt)));

    QueryRow row = await db.customSelect('SELECT syncMetaID, lastSyncedAt FROM syncMetas WHERE syncMetaID = ?', variables: [Variable.withInt(1)]).getSingle();

    expect(row.data['lastSyncedAt'], isA<String>());
    expect(row.data['lastSyncedAt'], equals('2026-01-05T10:30:00.000Z'));
  });

  test('lastSyncedAt null', () async {
    AppDatabase db = getDB();

    await db.into(db.syncMetas).insert(SyncMetasCompanion.insert(lastSyncedAt: Value(null)));
    SyncMeta syncMeta = await getSyncMeta(db, 1);

    expect(syncMeta.lastSyncedAt, isNull);
  });
}

void testLocalModifiedAt(AppDatabase Function() getDB) {
  test('set localModifiedAt (UTC)', () async {
    AppDatabase db = getDB();

    final DateTime localModifiedAt = DateTime.utc(2026, 1, 5, 10, 30);

    await db.into(db.syncMetas).insert(SyncMetasCompanion.insert(localModifiedAt: Value(localModifiedAt)));
    SyncMeta syncMeta = await getSyncMeta(db, 1);

    expect(syncMeta.localModifiedAt, equals(localModifiedAt));
    expect(syncMeta.localModifiedAt!.isUtc, isTrue);
  });

  test('check localModifiedAt format in db', () async {
    AppDatabase db = getDB();

    final DateTime localModifiedAt = DateTime.utc(2026, 1, 5, 10, 30);

    await db.into(db.syncMetas).insert(SyncMetasCompanion.insert(localModifiedAt: Value(localModifiedAt)));

    QueryRow row = await db.customSelect('SELECT syncMetaID, localModifiedAt FROM syncMetas WHERE syncMetaID = ?', variables: [Variable.withInt(1)]).getSingle();

    expect(row.data['localModifiedAt'], isA<String>());
    expect(row.data['localModifiedAt'], equals('2026-01-05T10:30:00.000Z'));
  });

  test('localModifiedAt null', () async {
    AppDatabase db = getDB();

    await db.into(db.syncMetas).insert(SyncMetasCompanion.insert(localModifiedAt: Value(null)));
    SyncMeta syncMeta = await getSyncMeta(db, 1);

    expect(syncMeta.localModifiedAt, isNull);
  });
}

void testLastBackupID(AppDatabase Function() getDB) {
  test('set lastBackupID', () async {
    AppDatabase db = getDB();

    const lastBackupID = 'backup-001';

    await db.into(db.syncMetas).insert(SyncMetasCompanion.insert(lastBackupID: Value(lastBackupID)));
    SyncMeta syncMeta = await getSyncMeta(db, 1);

    expect(syncMeta.lastBackupID, equals(lastBackupID));
  });

  test('lastBackupID null', () async {
    AppDatabase db = getDB();

    await db.into(db.syncMetas).insert(SyncMetasCompanion.insert(lastBackupID: Value(null)));
    SyncMeta syncMeta = await getSyncMeta(db, 1);

    expect(syncMeta.lastBackupID, isNull);
  });
}
