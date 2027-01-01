import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../api/google/google_drive_backup_storage.dart';
import '../interfaces/backup_storage.dart';
import 'account_auth_provider.dart';

// debug 版與 release 版用不同的備份檔名，開發時的測試不會覆蓋 release 版的備份
// 兩者屬於同一個 Google Cloud 專案，共用同一個 appDataFolder
const String _debugBackupFileName = 'meowlog_backup_debug.db';
const String _releaseBackupFileName = 'meowlog_backup.db';

final backupStorageProvider = Provider<BackupStorage>((ref) {
  final http.Client httpClient = http.Client();
  ref.onDispose(httpClient.close);

  return GoogleDriveBackupStorage(
    accountAuth: ref.watch(accountAuthProvider),
    httpClient: httpClient,
    fileName: kDebugMode ? _debugBackupFileName : _releaseBackupFileName,
  );
});
