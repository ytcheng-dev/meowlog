import 'dart:io';

import 'package:meowlog/interfaces/backup_storage.dart';

// 測試用的假 BackupStorage（從 SyncApi 的建構子注入）
// 每個方法：記錄參數；xxxError 不是 null 時拋出，否則回傳 xxxResult
class FakeBackupStorage implements BackupStorage {
  // find：記錄 email；預設沒有備份
  final List<String> findCalls = [];
  BackupProperties? findResult;
  Object? findError;

  // upload：記錄 email、file、properties
  final List<({String email, File file, BackupProperties properties})> uploadCalls = [];
  Object? uploadError;

  // download：記錄 email、destination；不寫入檔案
  final List<({String email, File destination})> downloadCalls = [];
  Object? downloadError;

  @override
  Future<BackupProperties?> find({required String email}) async {
    findCalls.add(email);

    final Object? error = findError;
    if (error != null) throw error;

    return findResult;
  }

  @override
  Future<void> upload({required String email, required File file, required BackupProperties properties}) async {
    uploadCalls.add((email: email, file: file, properties: properties));

    final Object? error = uploadError;
    if (error != null) throw error;
  }

  @override
  Future<void> download({required String email, required File destination}) async {
    downloadCalls.add((email: email, destination: destination));

    final Object? error = downloadError;
    if (error != null) throw error;
  }
}
