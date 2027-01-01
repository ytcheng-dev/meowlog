# 介面

> 專案名稱：喵誌（MeowLog）
> 最後修訂：2026/10/21（M2-5c）
> 說明：`app/lib/interfaces/` 的介面與它們的實作。介面是 api 的依賴，畫面不直接使用。目錄與依賴注入的寫法見「開發規範」（docs/design/開發規範.md）第 2、3 段。技術選型與同步的實作機制見「技術選型與架構」（docs/design/技術選型與架構.md）。

---

## 文件列表

| 介面 | 實作 | 文件 |
|---|---|---|
| `AccountAuth`（`interfaces/account_auth.dart`） | `GoogleAccountAuth`（`api/google/google_account_auth.dart`） | docs/design/interfaces/account_auth.md |
| `BackupStorage`（`interfaces/backup_storage.dart`） | `GoogleDriveBackupStorage`（`api/google/google_drive_backup_storage.dart`） | docs/design/interfaces/backup_storage.md |
| `LocalDatabaseFile`（`interfaces/local_database_file.dart`） | `SqliteLocalDatabaseFile`（`db/sqlite_local_database_file.dart`） | docs/design/interfaces/local_database_file.md |

兩個 Google 實作共用的設定，見「Google Cloud Console 設定」（docs/design/Google Cloud Console 設定.md）。

## 外部服務的介面

- 碰外部服務的功能分成登入介面（`AccountAuth`）與備份介面（`BackupStorage`）：介面放在 `interfaces/`，實作放在 `api/<服務>/`。兩者都是 api 的依賴，畫面不直接使用，與 entity 的用法相同：
  - 畫面 → api → 登入介面 → `GoogleAccountAuth` → `google_sign_in` → Google
  - 畫面 → api → 備份介面 → `GoogleDriveBackupStorage` → `googleapis` → Google（未來加上 iCloud 的實作）
- 登入與登出的完整流程（例如登入成功後檢查雲端、登出時清除 `syncMetas`）放在 api，因為牽涉到資料庫。介面只負責和外部服務溝通
- 備份介面是為了日後支援 iCloud 而抽象：api 只有一份，依平台注入不同的實作
- 登入介面只有 Google 的實作，因為 iCloud 使用裝置本身登入的 Apple ID，App 不需要另外登入，也沒有取得存取權這一步。登入介面抽象的目的是讓測試可以注入假的實作，不必連線到 Google
