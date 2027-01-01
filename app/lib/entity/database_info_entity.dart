import '../db/app_database.dart';

// 本機資料庫本身的資訊，沒有對應的資料表（docs/design/entity/database_info.md）
class DatabaseInfoEntity {
  DatabaseInfoEntity(this._db);

  final AppDatabase _db;

  // App 的 drift schema 版本；是程式碼裡的常數，不查詢資料庫
  int get schemaVersion => _db.schemaVersion;
}
