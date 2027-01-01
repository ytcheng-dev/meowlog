# BackupStorage

> 專案名稱：喵誌（MeowLog）
> 介面：`BackupStorage`（`interfaces/backup_storage.dart`）
> 實作：`GoogleDriveBackupStorage`（`api/google/google_drive_backup_storage.dart`）
> 最後修訂：2026/10/21（M2-5c）
> 說明：備份檔的儲存。共通的說明見「介面」（docs/design/interfaces/README.md）。備份檔屬性的內容見「技術選型與架構」（docs/design/技術選型與架構.md）的「同步的實作機制」。Google Cloud Console 的設定見「Google Cloud Console 設定」（docs/design/Google Cloud Console 設定.md）。
> 使用的 api：`SyncApi`（docs/design/api/sync.md）

---

## 介面（`BackupStorage`）

- 每個帳號只有一份備份檔，由實作自己找到那一份，介面上不出現檔案編號。因為每次同步一開始都要查詢屬性，查詢時就能取得編號。iCloud（CloudKit）的記錄名稱可以由 App 指定，也不需要編號
- Google 的實作從建構子接收 `AccountAuth`，方法的參數是 email。token 是 Google 才有的概念，所以不放在介面上，token 被拒絕時的處理也集中在 Google 的實作
- 方法與錯誤：

| 方法 | 作用 | 失敗時的錯誤碼 |
|---|---|---|
| `find(email:)` | 查詢雲端的備份檔，回傳屬性（`BackupProperties`），不下載檔案。沒有備份時回傳 `null` | `network`、`reauthRequired`、`failed` |
| `upload(email:, file:, properties:)` | 上傳備份檔並附上屬性。雲端已有備份時覆蓋，沒有時建立。失敗時雲端維持原本的備份 | 同上 |
| `download(email:, destination:)` | 把備份檔下載到 `destination`。雲端沒有備份時拋 `failed`。失敗時 `destination` 的內容不保證，由呼叫的 api 刪除 | 同上 |

- `BackupProperties` 是「技術選型與架構」的「同步的實作機制」表格裡的 5 個屬性，版本與數量是 `int`，`uploadedAt` 是 `DateTime`。值由 api 決定，存放方式由實作負責。它與介面放在同一個檔案
- 錯誤以 `BackupStorageException` 拋出，由同步 api 轉成 api 的錯誤碼（見「同步的 api」docs/design/api/sync.md 的「錯誤的轉換」）
- 「雲端備份是較新版本的 App 建立的」由 api 比對 `schemaVersion` 後判斷，不是備份介面的錯誤

## Google Drive 的實作（`GoogleDriveBackupStorage`）

- 用 `googleapis` 的 `DriveApi` 呼叫 Drive API，用 `googleapis_auth` 的 `authenticatedClient()` 把 token 字串包成 HTTP 用戶端
- 不使用 `extension_google_sign_in_as_googleapis_auth`。因為它需要 `google_sign_in` 的授權物件，`AccountAuth` 的介面就會出現套件的型別
- 每次操作都重新取得 token、建立用戶端，用完就關閉。底層的 `http.Client` 由 `backupStorageProvider` 建立，在 provider 被丟棄時關閉
- 檔名：debug 版是 `meowlog_backup_debug.db`，release 版是 `meowlog_backup.db`，由 `backupStorageProvider` 依 `kDebugMode` 選擇後傳入
  - 兩個版本屬於同一個 Google Cloud 專案，共用同一個 `appDataFolder`。分開檔名可以避免開發時的測試覆蓋 release 版的備份
  - 代價是換了版本，就看不到另一個版本的備份
  - 有人上傳過之後，檔名就不能更改，否則舊的備份會查不到
- 檔案類型是 `application/octet-stream`
- 查詢：在 `appDataFolder` 用檔名查詢，依修改時間由新到舊排序
- 查到多份同名檔案時（例如兩台裝置同時第一次上傳），使用最新的一份，其他的不刪。因為 `appDataFolder` 的檔案刪除後無法復原
- 覆蓋：用 `files.update` 更新既有的檔案，內容與屬性在同一個請求送出。不刪除再建立，避免中途失敗時雲端沒有備份
- 屬性的存放：Drive 的 appProperties 只能存字串。`int` 存成十進位字串，`uploadedAt` 轉成 UTC 後存成 ISO 8601（`Z` 結尾）
- 讀回時屬性缺漏、格式不對或沒有時區，都拋 `failed`，不回傳 `null`。因為雲端確實有一份備份，回傳 `null` 會讓 api 直接上傳覆蓋它
- 錯誤轉換集中在同一個方法，因為收到 401 時要拿到同一個 token 去清除：

| 發生的情況 | 轉成 |
|---|---|
| `AccountAuth` 拋 `reauthRequired` | `reauthRequired` |
| `AccountAuth` 拋其他錯誤 | `failed` |
| token 被拒絕：`googleapis_auth` 的 `AccessDeniedException`（回應帶有 `WWW-Authenticate` header，401 與缺少範圍的 403 都會帶），或 `status` 是 401 的 `DetailedApiRequestError` | 呼叫 `AccountAuth.clearDriveAccessToken()` 清掉暫存的 token（失敗時忽略），再拋 `reauthRequired` |
| `http` 的 `ClientException`、`SocketException`（實機斷線時拋出的是包著 `SocketException` 的 `ClientException`） | `network` |
| 其他 Drive 錯誤、本機檔案讀寫失敗、其他例外 | `failed` |

- 清 token 是為了讓手機的暫存不再回傳失效的 token，重新登入時才會再跳同意畫面
- 不自動重試（「規則與細節規格」4.4）
- 測試：從建構子注入假的 `AccountAuth` 與 `http` 套件的 `MockClient`，檢查送出的請求與錯誤轉換
- 實機確認了查詢、上傳、下載、覆蓋、debug 與 release 的檔名分開、離線時回報 `network`、撤銷授權後回報 `reauthRequired`。收到 401 並清 token 的路徑實機沒有觸發，由單元測試確認
