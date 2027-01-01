import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';

import 'app_database.dart';

import '../entity/sync_meta_entity.dart';

import '../interfaces/local_database_file.dart';

class SqliteLocalDatabaseFile implements LocalDatabaseFile{
  const SqliteLocalDatabaseFile({
    required this.currentDatabase,
    required this.reopenDatabase,
    required this.localDatabasePath,
    required this.localDatabaseSidecarPaths,
    required this.restoreTempPath,
    required this.snapshotPath
  });

  final AppDatabase Function() currentDatabase;
  final Future<void> Function() reopenDatabase;
  final Future<String> Function() localDatabasePath;
  final Future<List<String>> Function() localDatabaseSidecarPaths;
  final Future<String> Function() restoreTempPath;
  final Future<String> Function() snapshotPath;

  @override
  Future<T> withSnapshot<T>(Future<T> Function(File snapshot) action) async {
    final String snapshotFilePath;
    final File snapshotFile;
    try{
      snapshotFilePath = await snapshotPath();
    }
    catch(e) {
      throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '無法取得快照路徑：$e');
    }
    
    snapshotFile = File(snapshotFilePath);

    try{
      final bool isExists = await snapshotFile.exists();

      if (isExists) {
        await snapshotFile.delete();
      }
    }
    catch(e) {
      throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '無法刪除已存在的快照：$e');
    }

    try{
      final db = currentDatabase();
      await db.customStatement('VACUUM INTO ?', [snapshotFilePath]);
    }
    catch(e) {
      throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '產生快照失敗：$e');
    }
    

    try{
      return await action(snapshotFile);
    }
    finally {
      await _deleteQuietly(snapshotFile);
    }
  }

  @override
  Future<void> restore({
    required Future<void> Function(File destination) download,
    required String googleAccountEmail,
    required String backupID,
    required DateTime restoredAt,
  }) async {
    final String localDbPath, restoreTmpPath;
    final db = currentDatabase();

    try{
      localDbPath = await localDatabasePath();
      restoreTmpPath = await restoreTempPath();
    }
    catch(e) {
      throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '無法取得檔案路徑：$e');
    }

    // 刪除存在的暫存檔
    final File restoreTmpFile = File(restoreTmpPath);
    try{
      final bool isExist = await restoreTmpFile.exists();

      if (isExist) {
        await restoreTmpFile.delete();
      }
    }
    catch(e) {
      throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '無法刪除已存在的暫存檔：$e');
    }

    // 下載新的暫存檔
    try{
      await download(restoreTmpFile);
    }
    catch(e) {
      await _deleteQuietly(restoreTmpFile);
      
      rethrow;
    }

    // 檢查檔案的基本資訊
    try{
      await _checkFileBaseInfo(restoreTmpFile, db.schemaVersion);
    }
    catch(e) {
      await _deleteQuietly(restoreTmpFile);

      if (e is LocalDatabaseFileException) {
        rethrow;
      }
      else {
        throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '讀取暫存檔標頭失敗：$e');
      }
    }
    

    // 確認檔案可開啟, 調整暫存檔的 SyncMeta
    try{
      await _prepareRestoreTemp(restoreTmpFile, googleAccountEmail: googleAccountEmail, restoredAt: restoredAt, backupID: backupID);
    }
    catch(e) {
      await _deleteQuietly(restoreTmpFile);
      
      rethrow;
    }
    
    // 關閉本機資料庫
    try{
      // 只關閉連線，不呼叫 db.close()：
      // db.close() 會等每個監看中的查詢的監聽者收到結束事件，
      // 但 Riverpod 會暫停畫面上看不到的 StreamProvider，被暫停的監聽者收不到事件，close() 就會一直等。
      // 監看中的查詢由之後重新開啟時的作廢處理（Riverpod 會取消這些訂閱）。
      await db.executor.close();
    }
    catch(e) {
      await _recoverBeforeReplace(restoreTmpFile);

      throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '無法關閉本機資料庫：$e');
    }

    // 確認 journal 檔、-wal、-shm
    try{
      final List<String> sidecarPaths = await localDatabaseSidecarPaths();

      for (String sidecarPath in sidecarPaths) {
        final bool hasSidecar = await File(sidecarPath).exists();

        if (hasSidecar) {
          throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '本機資料庫旁邊有附屬檔案，不取代：$sidecarPath');
        }
      }
    }
    catch(e) {
      await _recoverBeforeReplace(restoreTmpFile);

      if (e is LocalDatabaseFileException) {
        rethrow;
      }
      else {
        throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '檢查本機資料庫的附屬檔案失敗：$e');
      }
    }

    //  取代：暫存檔 → 本機資料庫
    try{
      await restoreTmpFile.rename(localDbPath);
    }
    catch(e) {
      await _recoverBeforeReplace(restoreTmpFile);
      throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '取代本機資料庫失敗：$e');
    }

    // 重新開啟本機資料庫
    try{
      await reopenDatabase();
    }
    catch(e) {
      throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '取代後重新開啟本機資料庫失敗：$e');
    }
  }

  Future<void> _deleteQuietly(File f) async {
    try{
      await f.delete();
    }
    catch(e) {
      // 刪除失敗時忽略
    }
  }

  Future<void> _recoverBeforeReplace(File f) async {
    await _deleteQuietly(f);

    try{
      await reopenDatabase();
    }
    catch(e) {
      // 重新開啟失敗時忽略
    }
  }

  Future<void> _checkFileBaseInfo(File f, int dbSchemaVersion) async {
    final RandomAccessFile raf = await f.open();

    try{
      final fileHead = await raf.read(100);
      if (fileHead.length < 100) {
        throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '檔案為空或損毀，只讀到 ${fileHead.length} 個位元組');
      }

      if (String.fromCharCodes(fileHead.sublist(0, 16)) != 'SQLite format 3\x00') {
        throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '暫存檔不是 SQLite 檔案');
      }
      else {
        int fileUserVersion = ByteData.sublistView(fileHead).getInt32(60, Endian.big);

        if (fileUserVersion == 0) {
          throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '暫存檔的 user_version 是 0，不是喵誌建立的資料庫');
        }
        else if (fileUserVersion > dbSchemaVersion){
          throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.newerVersion, detail: '暫存檔的 user_version（$fileUserVersion）比 App 的 schemaVersion（$dbSchemaVersion）新');
        }
      }
    }
    finally{
      await raf.close();
    }
  }

  Future<void> _prepareRestoreTemp(File dbFile, {required String googleAccountEmail, required DateTime restoredAt, required String backupID}) async {
    final tmpDB = AppDatabase(NativeDatabase(dbFile));

    try{
      final rows = await tmpDB.customSelect('PRAGMA integrity_check').get();

      if (rows.length != 1 || rows.first.read<String>('integrity_check') != 'ok') {
        throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '暫存檔的 integrity_check 沒有通過：${rows.first.read<String>('integrity_check')}');
      }

      // 改寫暫存檔的 SyncMeta
      int count = await SyncMetaEntity(tmpDB).update(1, googleAccountEmail: googleAccountEmail, lastSyncedAt: restoredAt, localModifiedAt: restoredAt, lastBackupID: backupID);

      if (count != 1) {
        throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '暫存檔的 syncMetas 沒有 syncMetaID 為 1 的那一筆，影響筆數：$count');
      }
    }
    catch(e) {
      try{
        await tmpDB.close();
      }
      catch(tmpError) {
        // 關閉失敗時忽略
      }

      if (e is LocalDatabaseFileException) {
        rethrow;
      }
      else {
        throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '開啟暫存檔或改寫 syncMetas 失敗：$e');
      }
    }

    try{
      await  tmpDB.close();
    }
    catch(e) {
      throw LocalDatabaseFileException(LocalDatabaseFileErrorCode.failed, detail: '關閉暫存檔失敗：$e');
    }
    
  }
}