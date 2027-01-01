import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meowlog/db/app_database.dart';

import 'package:meowlog/models/sync_meta.dart';

void main() {
  group('db/app_database', () {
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

    testTriggerStructure(getDB);
    testTriggerRebuild();
    testTriggerBehavior(getDB);
    testClose();
  });
}

// 直接寫表名，不用 db.syncMetas.actualTableName，避免和實作用同一個來源
const String syncMetasTableName = 'syncMetas';
const List<String> triggerEvents = ['INSERT', 'UPDATE', 'DELETE'];

typedef TriggerInfo = ({String name, String tableName, String sql});

// 應該有 trigger 的表：從 sqlite_schema 推算，不用 drift 的 allTables（實作用 allTables 產生 trigger）
Future<List<String>> getExpectedTableNames(AppDatabase db) async {
  List<QueryRow> rows = await db.customSelect(
    "SELECT name FROM sqlite_schema WHERE type = 'table' AND name != ? AND name NOT GLOB 'sqlite_*'",
    variables: [Variable.withString(syncMetasTableName)]
  ).get();

  return rows.map((row) => row.read<String>('name')).toList();
}

Future<List<TriggerInfo>> getLocalModifiedTriggers(AppDatabase db) async {
  List<QueryRow> rows = await db.customSelect(
    "SELECT name, tbl_name, sql FROM sqlite_schema WHERE type = 'trigger' AND name GLOB 'localModified_*'"
  ).get();

  return rows.map((row) => (name: row.read<String>('name'), tableName: row.read<String>('tbl_name'), sql: row.read<String>('sql'))).toList();
}

// 從 sql 欄位判斷事件，只看 BEGIN 之前的部分，避免主體的 UPDATE syncMetas 被誤判；判斷不出來時回傳 null
String? getTriggerEvent(String sql) {
  final String header = sql.split(RegExp(r'\bBEGIN\b', caseSensitive: false)).first;
  final RegExpMatch? match = RegExp(r'\bAFTER\s+(INSERT|UPDATE|DELETE)\b', caseSensitive: false).firstMatch(header);

  return match?.group(1)!.toUpperCase();
}

Future<SyncMeta> getSyncMeta(AppDatabase db, int syncMetaID) {
  return (db.select(db.syncMetas)..where((row) => row.syncMetaID.equals(syncMetaID))).getSingle();
}

void testTriggerStructure(AppDatabase Function() getDB) {
  test('expected tables not empty', () async {
    AppDatabase db = getDB();

    List<String> expectedTableNames = await getExpectedTableNames(db);

    expect(expectedTableNames, isNotEmpty);
  });

  test('each table has exactly one localModified trigger per event', () async {
    AppDatabase db = getDB();

    List<String> expectedTableNames = await getExpectedTableNames(db);
    List<TriggerInfo> triggers = await getLocalModifiedTriggers(db);

    for (final tableName in expectedTableNames) {
      for (final event in triggerEvents) {
        int count = triggers.where((t) => t.tableName == tableName && getTriggerEvent(t.sql) == event).length;

        expect(count, equals(1), reason: '$tableName AFTER $event');
      }
    }
  });

  test('every localModified trigger has a recognizable event', () async {
    AppDatabase db = getDB();

    List<TriggerInfo> triggers = await getLocalModifiedTriggers(db);

    for (final trigger in triggers) {
      expect(getTriggerEvent(trigger.sql), isNotNull, reason: trigger.name);
    }
  });

  test('no trigger on syncMetas', () async {
    AppDatabase db = getDB();

    List<QueryRow> rows = await db.customSelect(
      "SELECT name FROM sqlite_schema WHERE type = 'trigger' AND tbl_name = ?",
      variables: [Variable.withString(syncMetasTableName)]
    ).get();

    expect(rows, isEmpty);
  });
}

// 暫存資料夾裡的資料庫檔案，測試結束時刪除整個資料夾
Future<File> createTempDBFile() async {
  final Directory dir = await Directory.systemTemp.createTemp('meowlog_app_database_test_');
  addTearDown(() => dir.delete(recursive: true));

  return File('${dir.path}${Platform.pathSeparator}app.sqlite');
}

// 開啟檔案資料庫執行 action，結束後一定關閉，避免 Windows 鎖住檔案而刪不掉暫存資料夾
Future<T> withFileDB<T>(File file, Future<T> Function(AppDatabase db) action) async {
  final AppDatabase db = AppDatabase(NativeDatabase(file));
  try {
    return await action(db);
  } finally {
    await db.close();
  }
}

Future<Set<String>> getLocalModifiedTriggerNames(AppDatabase db) async {
  List<TriggerInfo> triggers = await getLocalModifiedTriggers(db);

  return triggers.map((t) => t.name).toSet();
}

void testTriggerRebuild() {
  test('localModified triggers unchanged after reopen', () async {
    File file = await createTempDBFile();

    Set<String> before = await withFileDB(file, getLocalModifiedTriggerNames);
    Set<String> after = await withFileDB(file, getLocalModifiedTriggerNames);

    expect(after.length, equals(before.length));
    expect(after, equals(before));
  });

  test('stale localModified trigger dropped after reopen', () async {
    File file = await createTempDBFile();

    const String staleTriggerName = 'localModified_cats_old';

    Set<String> before = await withFileDB(file, (db) async {
      await db.customStatement('CREATE TRIGGER $staleTriggerName AFTER INSERT ON cats BEGIN SELECT 1; END');
      return getLocalModifiedTriggerNames(db);
    });
    Set<String> after = await withFileDB(file, getLocalModifiedTriggerNames);

    expect(before, contains(staleTriggerName));
    expect(after, isNot(contains(staleTriggerName)));
  });
}

// 先把 localModifiedAt 設成 2000-01-01（UTC），再新增一筆 cat
Future<DateTime> insertCatAfterResetLocalModifiedAt(AppDatabase db) async {
  final DateTime initialLocalModifiedAt = DateTime.utc(2000, 1, 1);

  await (db.update(db.syncMetas)..where((row) => row.syncMetaID.equals(1))).write(SyncMetasCompanion(localModifiedAt: Value(initialLocalModifiedAt)));
  await db.into(db.cats).insert(CatsCompanion.insert(name: 'testA'));

  return initialLocalModifiedAt;
}

void testTriggerBehavior(AppDatabase Function() getDB) {
  test('new database has one syncMeta with null fields', () async {
    AppDatabase db = getDB();

    List<SyncMeta> rows = await db.select(db.syncMetas).get();

    expect(rows.length, equals(1));
    expect(rows.first.syncMetaID, equals(1));
    expect(rows.first.googleAccountEmail, isNull);
    expect(rows.first.lastSyncedAt, isNull);
    expect(rows.first.localModifiedAt, isNull);   // 同時確認預設資料沒有觸發 trigger
    expect(rows.first.lastBackupID, isNull);
  });

  test('insert cats updates localModifiedAt (UTC)', () async {
    AppDatabase db = getDB();

    DateTime initialLocalModifiedAt = await insertCatAfterResetLocalModifiedAt(db);
    SyncMeta syncMeta = await getSyncMeta(db, 1);

    expect(syncMeta.localModifiedAt, isNotNull);
    expect(syncMeta.localModifiedAt!.isAfter(initialLocalModifiedAt), isTrue);
    expect(syncMeta.localModifiedAt!.isUtc, isTrue);
  });

  test('check localModifiedAt format in db after insert cats', () async {
    AppDatabase db = getDB();

    await insertCatAfterResetLocalModifiedAt(db);

    QueryRow row = await db.customSelect('SELECT syncMetaID, localModifiedAt FROM syncMetas WHERE syncMetaID = ?', variables: [Variable.withInt(1)]).getSingle();

    expect(row.data['localModifiedAt'], isA<String>());
    expect(row.data['localModifiedAt'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z$')));
  });
}

// 還原時會先自己關閉本機資料庫，之後 appDatabaseProvider 被作廢時，onDispose 會再呼叫一次 close()
void testClose() {
  test('對同一個 AppDatabase 呼叫兩次 close()，第二次不拋錯', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());

    // 先開啟：沒開啟過的資料庫，close() 什麼都不做，測不到重複關閉
    await db.customSelect('SELECT 1').get();
    await db.close();

    await expectLater(db.close(), completes);
  });
}
