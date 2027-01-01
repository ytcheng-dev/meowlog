import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:meowlog/db/app_database.dart';
import 'package:meowlog/db/sqlite_local_database_file.dart';

import 'package:meowlog/interfaces/backup_storage.dart';
import 'package:meowlog/interfaces/local_database_file.dart';

import 'package:meowlog/models/cat.dart';
import 'package:meowlog/models/sync_meta.dart';

import '../helper/cat_helper.dart';
import '../helper/sync_meta_helper.dart';

void main() {
  group('db/sqlite_local_database_file', () {
    testWithSnapshot();
    testRestoreSucceeded();
    testRestoreFailed();
  });
}

const String localCatName = 'localCat';
const String backupCatName = 'backupCat';
const String googleAccountEmail = 'restore@example.com';
const String backupID = 'restoreBackupID';
final DateTime restoredAt = DateTime.utc(2026, 10, 20, 10, 30);
const String sqliteHeader = 'SQLite format 3\x00';

// 本機資料庫旁邊的附屬檔案：檔名是 SQLite 的命名規則
const List<String> sidecarSuffixes = ['-journal', '-wal', '-shm'];

// 每個測試各自建立：暫存資料夾裡的本機資料庫、暫存檔、快照、雲端備份
class TestEnv {
  TestEnv(this.dir);

  final Directory dir;
  final List<AppDatabase> openedDBs = [];

  late AppDatabase localDB;
  int reopenCount = 0;
  Object? reopenError;

  String get localDatabasePath => p.join(dir.path, 'meowlog.sqlite');
  String get restoreTempPath => p.join(dir.path, 'meowlog_restore.sqlite');
  String get snapshotPath => p.join(dir.path, 'meowlog_snapshot.sqlite');
  String get cloudBackupPath => p.join(dir.path, 'cloud_backup.sqlite');

  AppDatabase openDB(File file) {
    final AppDatabase db = AppDatabase(NativeDatabase(file));
    openedDBs.add(db);

    return db;
  }

  // 記錄呼叫次數，在同一個路徑建立新的 AppDatabase 並開啟，再設為目前的實例
  Future<void> reopenDatabase() async {
    reopenCount++;

    if (reopenError != null) {
      throw reopenError!;
    }

    final AppDatabase db = openDB(File(localDatabasePath));
    await db.customSelect('SELECT 1').get();
    localDB = db;
  }

  SqliteLocalDatabaseFile createLocalDatabaseFile() {
    return SqliteLocalDatabaseFile(
      currentDatabase: () => localDB,
      reopenDatabase: reopenDatabase,
      localDatabasePath: () async => localDatabasePath,
      localDatabaseSidecarPaths: () async => ['$localDatabasePath-journal', '$localDatabasePath-wal', '$localDatabasePath-shm'],
      restoreTempPath: () async => restoreTempPath,
      snapshotPath: () async => snapshotPath,
    );
  }

  // 先關閉所有開啟過的 AppDatabase，因為 Windows 無法刪除開啟中的檔案；重複關閉不會拋錯
  Future<void> dispose() async {
    for (final AppDatabase db in openedDBs) {
      await db.close();
    }

    await dir.delete(recursive: true);
  }
}

// 建立測試環境，本機資料庫裡有一隻 localCat
Future<TestEnv> createTestEnv() async {
  final Directory dir = await Directory.systemTemp.createTemp('meowlog_sqlite_local_database_file_test_');
  final TestEnv env = TestEnv(dir);
  addTearDown(env.dispose);

  env.localDB = env.openDB(File(env.localDatabasePath));
  await CatHelper.insertCat(env.localDB, name: localCatName);

  return env;
}

// 用另一個 AppDatabase 建立雲端備份，裡面有一隻 backupCat；modify 是額外的修改
Future<void> createCloudBackup(TestEnv env, {Future<void> Function(AppDatabase db)? modify}) async {
  final AppDatabase db = AppDatabase(NativeDatabase(File(env.cloudBackupPath)));

  try {
    await CatHelper.insertCat(db, name: backupCatName);

    if (modify != null) {
      await modify(db);
    }
  } finally {
    await db.close();
  }
}

// 把雲端備份複製到 destination
Future<void> Function(File destination) copyDownload(TestEnv env) {
  return (File destination) async {
    await File(env.cloudBackupPath).copy(destination.path);
  };
}

Future<void> restore(TestEnv env, Future<void> Function(File destination) download) {
  return env.createLocalDatabaseFile().restore(
    download: download,
    googleAccountEmail: googleAccountEmail,
    backupID: backupID,
    restoredAt: restoredAt,
  );
}

// 改寫第 60～63 個位元組（user_version，big-endian）
Future<void> writeUserVersion(String path, int userVersion) async {
  final File file = File(path);
  final Uint8List bytes = await file.readAsBytes();

  ByteData.sublistView(bytes).setInt32(60, userVersion, Endian.big);
  await file.writeAsBytes(bytes);
}

Future<String> readHeader(File file) async {
  final Uint8List bytes = await file.readAsBytes();

  return String.fromCharCodes(bytes.sublist(0, 16));
}

Future<List<String>> getCatNames(AppDatabase db) async {
  final List<QueryRow> rows = await db.customSelect('SELECT name FROM cats ORDER BY catID').get();

  return rows.map((row) => row.read<String>('name')).toList();
}

Matcher throwsLocalDatabaseFileException(LocalDatabaseFileErrorCode code) {
  return throwsA(isA<LocalDatabaseFileException>().having((e) => e.code, 'code', code));
}

Future<void> expectRestoreTempDeleted(TestEnv env) async {
  expect(await File(env.restoreTempPath).exists(), isFalse);
}

void testWithSnapshot() {
  group('withSnapshot', () {
    test('action 拿到的快照是 SQLite 檔案，內容包含本機資料庫的資料，回傳 action 的回傳值', () async {
      final TestEnv env = await createTestEnv();
      const String actionResult = 'actionResult';

      String? header;
      List<String>? catNames;

      final String res = await env.createLocalDatabaseFile().withSnapshot((snapshot) async {
        header = await readHeader(snapshot);

        final AppDatabase snapshotDB = env.openDB(snapshot);
        try {
          catNames = await getCatNames(snapshotDB);
        } finally {
          await snapshotDB.close();
        }

        return actionResult;
      });

      expect(res, equals(actionResult));
      expect(header, equals(sqliteHeader));
      expect(catNames, equals([localCatName]));
    });

    test('action 成功後，快照被刪除', () async {
      final TestEnv env = await createTestEnv();

      bool? existsInAction;

      await env.createLocalDatabaseFile().withSnapshot((snapshot) async {
        existsInAction = await snapshot.exists();
      });

      expect(existsInAction, isTrue);
      expect(await File(env.snapshotPath).exists(), isFalse);
    });

    test('action 拋錯後，快照被刪除，錯誤原樣拋出', () async {
      final TestEnv env = await createTestEnv();
      const BackupStorageException error = BackupStorageException(BackupStorageErrorCode.network);

      bool? existsInAction;

      await expectLater(
        env.createLocalDatabaseFile().withSnapshot<void>((snapshot) async {
          existsInAction = await snapshot.exists();
          throw error;
        }),
        throwsA(same(error))
      );

      expect(existsInAction, isTrue);
      expect(await File(env.snapshotPath).exists(), isFalse);
    });

    test('上一次留下的快照存在時，仍然能產生快照', () async {
      final TestEnv env = await createTestEnv();
      await File(env.snapshotPath).writeAsString('leftover');

      final String header = await env.createLocalDatabaseFile().withSnapshot(readHeader);

      expect(header, equals(sqliteHeader));
    });
  });
}

void testRestoreSucceeded() {
  group('restore 成功', () {
    test('本機資料庫變成雲端備份的內容，改寫 syncMetas，刪除暫存檔，重新開啟本機資料庫', () async {
      final TestEnv env = await createTestEnv();
      await createCloudBackup(env);

      final AppDatabase oldDB = env.localDB;

      await restore(env, copyDownload(env));

      expect(await getCatNames(env.localDB), equals([backupCatName]));

      final SyncMeta? syncMeta = await SyncMetaHelper.querySyncMeta(env.localDB, 1);
      SyncMetaHelper.expectASyncMeta(syncMeta,
                                     googleAccountEmail: googleAccountEmail,
                                     lastSyncedAt: restoredAt,
                                     localModifiedAt: restoredAt,
                                     lastBackupID: backupID);

      await expectRestoreTempDeleted(env);
      expect(env.reopenCount, equals(1));

      // 舊的本機資料庫實例已經關閉：關閉後再查詢，drift 會拋 StateError
      await expectLater(() => oldDB.customSelect('SELECT 1').get(), throwsA(isA<StateError>()));
    });

    test('上一次留下的暫存檔存在時，download 收到的 destination 不存在', () async {
      final TestEnv env = await createTestEnv();
      await createCloudBackup(env);
      await File(env.restoreTempPath).writeAsString('leftover');

      bool? destinationExists;

      await restore(env, (destination) async {
        destinationExists = await destination.exists();
        await copyDownload(env)(destination);
      });

      expect(destinationExists, isFalse);
    });

    test('本機資料庫上有被暫停的監聽者時，仍然能完成還原', () async {
      final TestEnv env = await createTestEnv();
      await createCloudBackup(env);

      // 模擬 Riverpod 暫停畫面上看不到的 StreamProvider：listen 之後立刻暫停
      final StreamSubscription<List<Cat>> subscription = env.localDB.select(env.localDB.cats).watch().listen((_) {});
      subscription.pause();
      addTearDown(subscription.cancel);

      // 加上逾時，避免關閉本機資料庫時一直等被暫停的監聽者，測試無限等待
      await restore(env, copyDownload(env)).timeout(const Duration(seconds: 5));

      expect(await getCatNames(env.localDB), equals([backupCatName]));
      expect(env.reopenCount, equals(1));
    });
  });
}

void testRestoreFailed() {
  group('restore 失敗', () {
    test('download 拋錯：原樣拋出，刪除暫存檔，不重新開啟本機資料庫', () async {
      final TestEnv env = await createTestEnv();
      const BackupStorageException error = BackupStorageException(BackupStorageErrorCode.network);

      // 先寫入一部分再拋錯，暫存檔被刪除才有意義
      await expectLater(
        restore(env, (destination) async {
          await destination.writeAsString('partial');
          throw error;
        }),
        throwsA(same(error))
      );

      await expectRestoreTempDeleted(env);
      expect(env.reopenCount, equals(0));
    });

    test('暫存檔是空檔案：failed，刪除暫存檔，不重新開啟本機資料庫', () async {
      final TestEnv env = await createTestEnv();

      await expectLater(
        restore(env, (destination) async {
          await destination.writeAsBytes([]);
        }),
        throwsLocalDatabaseFileException(LocalDatabaseFileErrorCode.failed)
      );

      await expectRestoreTempDeleted(env);
      expect(env.reopenCount, equals(0));
    });

    test('暫存檔不是 SQLite 檔案：failed，刪除暫存檔，不重新開啟本機資料庫', () async {
      final TestEnv env = await createTestEnv();

      await expectLater(
        restore(env, (destination) async {
          await destination.writeAsBytes(List<int>.filled(200, 0x61));
        }),
        throwsLocalDatabaseFileException(LocalDatabaseFileErrorCode.failed)
      );

      await expectRestoreTempDeleted(env);
      expect(env.reopenCount, equals(0));
    });

    test('暫存檔的 user_version 是 0：failed，刪除暫存檔，不重新開啟本機資料庫', () async {
      final TestEnv env = await createTestEnv();
      await createCloudBackup(env);
      await writeUserVersion(env.cloudBackupPath, 0);

      await expectLater(restore(env, copyDownload(env)), throwsLocalDatabaseFileException(LocalDatabaseFileErrorCode.failed));

      await expectRestoreTempDeleted(env);
      expect(env.reopenCount, equals(0));
    });

    test('暫存檔的 user_version 比 App 的 schemaVersion 大：newerVersion，刪除暫存檔，不重新開啟本機資料庫', () async {
      final TestEnv env = await createTestEnv();
      await createCloudBackup(env);
      await writeUserVersion(env.cloudBackupPath, env.localDB.schemaVersion + 1);

      await expectLater(restore(env, copyDownload(env)), throwsLocalDatabaseFileException(LocalDatabaseFileErrorCode.newerVersion));

      await expectRestoreTempDeleted(env);
      expect(env.reopenCount, equals(0));
    });

    test('暫存檔的 syncMetas 沒有那一筆：failed，刪除暫存檔，不重新開啟本機資料庫', () async {
      final TestEnv env = await createTestEnv();
      await createCloudBackup(env, modify: (db) => db.customStatement('DELETE FROM syncMetas'));

      await expectLater(restore(env, copyDownload(env)), throwsLocalDatabaseFileException(LocalDatabaseFileErrorCode.failed));

      await expectRestoreTempDeleted(env);
      expect(env.reopenCount, equals(0));
    });

    test('暫存檔的 syncMetas 是舊的表結構（沒有 localModifiedAt）：failed，刪除暫存檔，不重新開啟本機資料庫', () async {
      final TestEnv env = await createTestEnv();

      // trigger 有用到 localModifiedAt，要先刪除，SQLite 才允許刪除這個欄位
      await createCloudBackup(env, modify: (db) async {
        final List<QueryRow> rows = await db.customSelect("SELECT name FROM sqlite_schema WHERE type = 'trigger' AND name GLOB 'localModified_*'").get();
        for (final QueryRow row in rows) {
          await db.customStatement('DROP TRIGGER ${row.read<String>('name')}');
        }

        await db.customStatement('ALTER TABLE syncMetas DROP COLUMN localModifiedAt');
      });

      await expectLater(restore(env, copyDownload(env)), throwsLocalDatabaseFileException(LocalDatabaseFileErrorCode.failed));

      await expectRestoreTempDeleted(env);
      expect(env.reopenCount, equals(0));
    });

    for (final String suffix in sidecarSuffixes) {
      test('本機資料庫旁邊有 $suffix 檔：failed，刪除暫存檔，重新開啟本機資料庫，本機資料庫的內容沒有改變', () async {
        final TestEnv env = await createTestEnv();
        await createCloudBackup(env);

        // 內容不重要，只要檔案存在
        await File('${env.localDatabasePath}$suffix').writeAsBytes([]);

        await expectLater(restore(env, copyDownload(env)), throwsLocalDatabaseFileException(LocalDatabaseFileErrorCode.failed));

        await expectRestoreTempDeleted(env);
        expect(env.reopenCount, equals(1));
        expect(await getCatNames(env.localDB), equals([localCatName]));
      });
    }

    test('本機資料庫旁邊有 journal 檔，重新開啟也失敗：拋出原本的錯誤，不是重新開啟的錯誤', () async {
      final TestEnv env = await createTestEnv();
      await createCloudBackup(env);
      await File('${env.localDatabasePath}-journal').writeAsBytes([]);

      env.reopenError = StateError('reopen');

      await expectLater(restore(env, copyDownload(env)), throwsLocalDatabaseFileException(LocalDatabaseFileErrorCode.failed));

      await expectRestoreTempDeleted(env);
      expect(env.reopenCount, equals(1));
    });
  });
}
