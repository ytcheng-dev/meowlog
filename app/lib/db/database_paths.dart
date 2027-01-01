import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

// 檔名寫死，不可修改
// 已有使用者的本機資料庫後，改了檔名，App 會找不到舊的資料
const String _databaseFileName = 'meowlog.sqlite',
             _restoreTempFileName = 'meowlog_restore.sqlite',
             _snapshotFileName = 'meowlog_snapshot.sqlite';

// 本機資料庫檔案路徑
Future<String> localDatabasePath() async {
  Directory documentsDir = await _getDocumentsDir();

  return p.join(documentsDir.path, _databaseFileName);
}

// 從雲端下載的暫存檔路徑
// 暫存檔必須和本機資料庫在同一個資料夾，才能保證將暫存檔 rename 成本機資料庫的時候可以正常操作
Future<String> restoreTempPath() async {
  Directory documentsDir = await _getDocumentsDir();

  return p.join(documentsDir.path, _restoreTempFileName);
}

// 快照檔路徑
Future<String> snapshotPath() async {
  Directory cacheDir = await getTemporaryDirectory();

  return p.join(cacheDir.path, _snapshotFileName);
}

// 本機資料庫旁邊的附屬檔案（journal 檔、-wal、-shm）
// 名稱是 SQLite 的命名規則，不能修改
Future<List<String>> localDatabaseSidecarPaths() async {
  String dbPath = await localDatabasePath();

  return [
    '$dbPath-journal',
    '$dbPath-wal',
    '$dbPath-shm'
  ];
}

Future<Directory> _getDocumentsDir() async {
  return getApplicationDocumentsDirectory();
}
