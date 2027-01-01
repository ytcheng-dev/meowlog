import 'dart:io';

// 備份檔的儲存（docs/design/interfaces/backup_storage.md）
// 是 api 的依賴，畫面不直接使用；Google 的實作：api/google/google_drive_backup_storage.dart
// 每個帳號只有一份備份檔；實作自己找到那一份，介面上不出現檔案編號
abstract interface class BackupStorage {
  // 查詢 email 這個帳號在雲端的備份檔，回傳它的屬性，不下載檔案；沒有備份時回傳 null
  // 失敗時拋出 BackupStorageException：
  //   network：沒有網路
  //   reauthRequired：需要重新登入
  //   failed：其他失敗，包括屬性缺漏或格式不對
  Future<BackupProperties?> find({required String email});

  // 把 file 上傳成 email 這個帳號的備份檔，並附上 properties；雲端已有備份時覆蓋，沒有時建立
  // 失敗時雲端維持原本的備份
  // 失敗時拋出 BackupStorageException：network、reauthRequired、failed
  Future<void> upload({required String email, required File file, required BackupProperties properties});

  // 把 email 這個帳號在雲端的備份檔下載到 destination
  // 失敗時 destination 的內容不保證，由呼叫的一方刪除
  // 失敗時拋出 BackupStorageException：network、reauthRequired、failed（包括雲端沒有備份）
  Future<void> download({required String email, required File destination});
}

// 備份檔的屬性（「技術選型與架構」的「同步的實作機制」）
// 值由 api 決定；存放方式由實作負責
class BackupProperties {
  const BackupProperties({
    required this.formatVersion,
    required this.schemaVersion,
    required this.backupID,
    required this.uploadedAt,
    required this.catCount,
  });

  // 備份檔格式版本
  final int formatVersion;
  // 上傳時的 drift schema 版本
  final int schemaVersion;
  // 每次上傳時產生的備份編號
  final String backupID;
  // 上傳時間（上傳那台裝置的時鐘）
  final DateTime uploadedAt;
  // 貓的數量（包括已封存的貓）
  final int catCount;
}

enum BackupStorageErrorCode {
  network('沒有網路'),
  reauthRequired('需要重新登入：授權已失效'),
  failed('查詢、上傳或下載備份檔失敗');

  const BackupStorageErrorCode(this.message);

  final String message;
}

class BackupStorageException implements Exception {
  const BackupStorageException(this.code, {this.detail});

  final BackupStorageErrorCode code;
  final String? detail;

  @override
  String toString() {
    String msg = 'BackupStorageException($code) ${code.message}';

    if (detail != null) {
      msg += ' ($detail)';
    }

    return msg;
  }
}
