import 'dart:io';

// 本機資料庫檔案的快照與還原（docs/design/interfaces/local_database_file.md）
// 是 api 的依賴，畫面不直接使用；實作：db/sqlite_local_database_file.dart
// 上傳指本機 → 雲端，還原指雲端 → 本機
abstract interface class LocalDatabaseFile {
  // 用 VACUUM INTO 從本機資料庫產生快照，交給 action 使用（例如上傳）
  // action 結束後，不論成功或失敗都刪除快照
  // action 拋出的錯誤原樣拋出，不轉換
  // 產生快照失敗時拋出 LocalDatabaseFileException：failed
  Future<T> withSnapshot<T>(Future<T> Function(File snapshot) action);

  // 還原：
  //   呼叫 download，把雲端備份下載到暫存檔
  //   確認暫存檔可以使用，在暫存檔上改寫 syncMetas：
  //     googleAccountEmail、lastBackupID 是 backupID、lastSyncedAt 與 localModifiedAt 都是 restoredAt
  //   關閉本機資料庫，用暫存檔取代，重新開啟
  // 取代之前失敗時，本機資料庫維持原狀
  // download 拋出的錯誤原樣拋出，不轉換
  // 其他失敗時拋出 LocalDatabaseFileException：
  //   newerVersion：暫存檔的 user_version 比 App 的 schemaVersion 新
  //   failed：其他失敗
  Future<void> restore({
    required Future<void> Function(File destination) download,
    required String googleAccountEmail,
    required String backupID,
    required DateTime restoredAt,
  });
}

enum LocalDatabaseFileErrorCode {
  newerVersion('雲端備份是較新版本的 App 建立的'),
  failed('產生快照或還原失敗');

  const LocalDatabaseFileErrorCode(this.message);

  final String message;
}

class LocalDatabaseFileException implements Exception {
  const LocalDatabaseFileException(this.code, {this.detail});

  final LocalDatabaseFileErrorCode code;
  final String? detail;

  @override
  String toString() {
    String msg = 'LocalDatabaseFileException($code) ${code.message}';

    if (detail != null) {
      msg += ' ($detail)';
    }

    return msg;
  }
}
