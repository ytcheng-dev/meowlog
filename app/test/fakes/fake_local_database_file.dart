import 'dart:io';

import 'package:meowlog/interfaces/local_database_file.dart';

// 測試用的假 LocalDatabaseFile（從 SyncApi 的建構子注入）
// 每個方法：記錄參數；xxxError 不是 null 時拋出
// 兩個 File 只是物件，不會真的建立檔案
class FakeLocalDatabaseFile implements LocalDatabaseFile {
  // withSnapshot：記錄呼叫次數；用 snapshotFile 呼叫 action，回傳 action 的結果
  // withSnapshotError 不是 null 時拋出，不呼叫 action（模擬產生快照失敗）
  int withSnapshotCalls = 0;
  final File snapshotFile = File('fake_snapshot.sqlite');
  Object? withSnapshotError;

  // restore：記錄參數；用 restoreDestination 呼叫 download，download 的錯誤原樣拋出
  // download 成功後，restoreError 不是 null 時拋出（模擬下載之後才發現的失敗）
  final List<({String googleAccountEmail, String backupID, DateTime restoredAt})> restoreCalls = [];
  final File restoreDestination = File('fake_restore.sqlite');
  Object? restoreError;

  // restore 成功的最後呼叫，用來測試「restore() 之後不再使用 entity」
  Future<void> Function()? onRestored;

  @override
  Future<T> withSnapshot<T>(Future<T> Function(File snapshot) action) async {
    withSnapshotCalls++;

    final Object? error = withSnapshotError;
    if (error != null) throw error;

    return await action(snapshotFile);
  }

  @override
  Future<void> restore({
    required Future<void> Function(File destination) download,
    required String googleAccountEmail,
    required String backupID,
    required DateTime restoredAt,
  }) async {
    restoreCalls.add((googleAccountEmail: googleAccountEmail, backupID: backupID, restoredAt: restoredAt));

    await download(restoreDestination);

    final Object? error = restoreError;
    if (error != null) throw error;

    final Future<void> Function()? callback = onRestored;
    if (callback != null) await callback();
  }
}
