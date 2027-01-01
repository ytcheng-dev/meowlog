# M2-4 Drive 備份實作參考

> 用途：實作 `GoogleDriveBackupStorage` 時查閱用，整理 M2-4 對話中定案的內容。不是規格文件，定案的內容已經寫進「技術選型與架構」等設計文件。
> 內容以 M2-4 結束時的實作為準，之後不另外更新。規格以「技術選型與架構」為準。
> 整理日期：2026/10/18（M2-4）

---

## 1. 目標與範圍

`GoogleDriveBackupStorage` 是備份介面 `BackupStorage` 的 Google Drive 實作，在 Drive 的 `appDataFolder` 查詢、上傳、下載備份檔。

| 檔案 | 內容 |
|---|---|
| `lib/interfaces/backup_storage.dart` | 介面 `BackupStorage`、`BackupProperties`、`BackupStorageErrorCode`、`BackupStorageException` |
| `lib/api/google/google_drive_backup_storage.dart` | Google Drive 的實作 |
| `lib/api/google/google_oauth_config.dart` | `googleDriveScopes`（與 `GoogleAccountAuth` 共用） |
| `lib/providers/backup_storage_provider.dart` | 建立實作：依 `kDebugMode` 選檔名，傳入 `AccountAuth` 與 `http.Client()` |

**負責**
- 取得 token、呼叫 Drive API、把 `BackupProperties` 與 appProperties 互相轉換、把錯誤轉成 `BackupStorageException`
- 每個帳號只有一份備份檔，實作每次用固定的檔名查出檔案編號；介面上不出現檔案編號

**不負責**（M2-5 的 api 處理）
- 決定屬性的值（`backupID`、`uploadedAt`、數量等）
- 判斷要上傳還是還原、比對 `schemaVersion`
- 建立與刪除下載用的暫存檔：`download()` 失敗時，`destination` 的內容不保證，由 api 刪除

## 2. 已定案的設定

| 項目 | 內容 |
|---|---|
| 存放位置 | `appDataFolder`（使用者看不到，只有喵誌能存取；同一個 Google Cloud 專案的 debug 版與 release 版共用） |
| 檔名 | debug 版 `meowlog_backup_debug.db`，release 版 `meowlog_backup.db`；由 `backupStorageProvider` 選擇後從建構子傳入 |
| 檔案類型 | `application/octet-stream` |
| 覆蓋 | 用 `files.update` 更新既有檔案，不刪除再建立，因為中途失敗時雲端仍保留原本的備份 |
| 同名多份 | 依修改時間由新到舊排序，使用第一筆；其他的不刪，開發模式下用 `debugPrint` 記錄 |
| 範圍 | `googleDriveScopes`（`drive.appdata`） |

**appProperties**（每個屬性的 key 與 value 加起來最多 124 bytes）

| key | `BackupProperties` 的型別 | 存成的字串 |
|---|---|---|
| `formatVersion` | `int` | 十進位，例如 `1` |
| `schemaVersion` | `int` | 十進位 |
| `backupID` | `String` | 原樣 |
| `uploadedAt` | `DateTime` | 先轉成 UTC，再存 ISO 8601，例如 `2026-10-18T01:45:00.000Z` |
| `catCount` | `int` | 十進位 |
| `recordCount` | `int` | 十進位 |

讀回時缺少任何一個 key，或格式不對，`find()` 拋 `failed`（不回傳 `null`，因為雲端確實有一份備份，回傳 `null` 會讓 api 直接上傳覆蓋它）。

## 3. 流程

以 `upload()` 為例：

```mermaid
sequenceDiagram
    participant S as GoogleDriveBackupStorage
    participant A as AccountAuth
    participant C as authenticatedClient
    participant D as DriveApi
    participant G as Google Drive
    S->>A: getDriveAccessToken(email)
    A-->>S: token 字串
    S->>C: 用 _httpClient 與 token 建立
    S->>D: DriveApi(authClient)
    S->>D: files.list(...)
    D->>C: GET /drive/v3/files?...
    C->>G: 加上 Authorization: Bearer token
    G-->>S: 查到的檔案（或空清單）
    S->>D: files.update(...) 或 files.create(...)
    D->>C: PATCH 或 POST /upload/drive/v3/files
    C->>G: 同上
    G-->>S: 完成
    S->>C: close()（不會關閉 _httpClient）
```

- `authenticatedClient` 只負責在每個請求加上 token；`DriveApi` 把它當成普通的 HTTP 用戶端使用
- token 每次操作都重新取得，所以 `authClient` 與 `DriveApi` 也每次重新建立，用完就關閉
- `_httpClient` 由 provider 建立，在 provider 被丟棄時關閉；App 執行期間一直重複使用，閒置的連線會自己關閉

三個方法的請求：

| 方法 | 請求 |
|---|---|
| `find()` | `files.list` |
| `upload()` | `files.list`，再加上 `files.update`（有檔案時）或 `files.create`（沒有時） |
| `download()` | `files.list`，再加上 `files.get`（`alt=media`） |

## 4. 方法

### `_run`（私有）

```dart
Future<T> _run<T>(String email, Future<T> Function(drive.DriveApi api) action)
```

1. `_accountAuth.getDriveAccessToken(email: email)` 取得 token；`AccountAuthException` 依第 6 段轉換
2. 用 token 建立 `authClient` 與 `drive.DriveApi(authClient)`
3. `try` 裡 `return await action(api)`
4. `catch` 依第 6 段轉換；自己拋的 `BackupStorageException` 原樣拋出
5. `finally` 呼叫 `authClient.close()`

### `_findFile`（私有）

```dart
Future<drive.File?> _findFile(drive.DriveApi api)
```

- `api.files.list(...)`，參數：

| 參數 | 值 | 作用 |
|---|---|---|
| `spaces` | `'appDataFolder'` | 只在 `appDataFolder` 裡查 |
| `q` | `"name = '$_fileName'"` | Drive 的查詢語法，字串用單引號 |
| `orderBy` | `'modifiedTime desc'` | 最新的排在第一筆 |
| `$fields` | `'files(id, appProperties)'` | 只取需要的欄位；不指定的話 `appProperties` 不會回傳 |

- 回傳 `.files` 的第一筆，沒有就回傳 `null`；兩筆以上時開發模式下 `debugPrint`

### `find()`

- `_run` 包住：`_findFile` 回傳 `null` 時回傳 `null`；否則把 `appProperties` 轉成 `BackupProperties`
- 轉換另外寫成私有方法：缺 key、`int.tryParse` 或 `DateTime.tryParse` 回傳 `null` 時，拋 `failed`，`detail` 寫出是哪個屬性
- `DateTime.parse` 讀 `Z` 結尾的字串，得到的是 UTC 的 `DateTime`

### `upload()`

```dart
return _runDriveApi(email, (drive.DriveApi api) async {
  final drive.File? existing = await _findFile(api);
  // 1. 用 6 個 key 常數組 appProperties（int 用 toString()，uploadedAt 用 toUtc().toIso8601String()）
  // 2. 建立 drive.Media
  // 3. existing 是 null：files.create；不是 null：files.update
});
```

- 沒有檔案：`api.files.create(drive.File(name: ..., mimeType: ..., parents: ['appDataFolder'], appProperties: ...), uploadMedia: media)`
- 有檔案：`api.files.update(drive.File(appProperties: ...), existing.id!, uploadMedia: media)`；`request` 只設 `appProperties`，不能設 `parents`（Drive 規定改父資料夾要用 `addParents`）
- `uploadMedia` 是 `drive.Media(file.openRead(), await file.length())`；`openRead()` 回傳的資料流只能讀一次，所以 `Media` 在送出前建立一次就好
- `existing.id` 的型別是 `String?`；`_findFile` 有要求回傳 `id`，正常一定有值，用 `!` 或檢查後拋 `failed` 都可以
- `'application/octet-stream'` 與 `'appDataFolder'` 都出現在兩個以上的地方，可以比照 key 改成 `static const`
- `appProperties` 每次都送齊 6 個；`files.update` 只改送出的欄位，所以舊值會全部被換掉
- 內容與屬性在同一個請求送出，不會出現「內容換了、屬性還是舊的」的情況

### `download()`

```dart
return _runDriveApi(email, (drive.DriveApi api) async {
  final drive.File? existing = await _findFile(api);
  // 1. existing 是 null：拋 failed（detail：雲端沒有備份）
  // 2. files.get(..., downloadOptions: drive.DownloadOptions.fullMedia)，結果轉型成 drive.Media
  // 3. 寫進 destination
});
```

- `files.get` 回傳 `Object`，用 `as drive.Media` 轉型
- 寫入時用 `finally` 關閉寫入端，下載到一半失敗時也會關閉；檔案內容不完整沒關係，介面約定由 api 刪除暫存檔

```dart
final IOSink sink = destination.openWrite();
try {
  await sink.addStream(media.stream);
}
finally {
  await sink.close();
}
```

- 不需要另外 `catch`：拋出的例外會照 `find()` 的路徑傳到 `_runDriveApi` 轉換

## 5. 會用到的套件成員

```dart
import 'package:clock/clock.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/googleapis_auth.dart';
import 'package:http/http.dart' as http;
```

| 成員 | 來自 | 做什麼 |
|---|---|---|
| `authenticatedClient(baseClient, credentials)` | `googleapis_auth` | 建立在每個請求加上 token 的用戶端；不檢查過期時間、不自動更新 token；回應帶有 `WWW-Authenticate` header 時拋 `AccessDeniedException` |
| `AccessCredentials(accessToken, refreshToken, scopes)` | `googleapis_auth` | `authenticatedClient` 要求的格式；`refreshToken` 填 `null`，`scopes` 填 `googleDriveScopes` |
| `AccessToken(type, data, expiry)` | `googleapis_auth` | `type` 填 `'Bearer'`；`data` 是 token 字串；`expiry` 必須是 UTC，填 `clock.now().toUtc().add(const Duration(hours: 1))` |
| `AccessDeniedException` | `googleapis_auth` | token 被拒絕（見第 6 段） |
| `drive.DriveApi(client)` | `googleapis` | Drive API 的入口；`client` 傳 `authClient`，不是 `_httpClient` |
| `files.list(...)` | `googleapis` | 回傳 `FileList`，檔案在 `.files` |
| `files.create(request, uploadMedia:)` | `googleapis` | 建立檔案，回傳 `drive.File` |
| `files.update(request, fileId, uploadMedia:)` | `googleapis` | 覆蓋指定編號的檔案，回傳 `drive.File` |
| `files.get(fileId, downloadOptions:)` | `googleapis` | 回傳型別是 `Object`；`DownloadOptions.fullMedia` 時是 `drive.Media` |
| `drive.File` | `googleapis` | Drive 的檔案資料：`id`、`name`、`mimeType`、`parents`、`appProperties`（`Map<String, String>?`） |
| `drive.Media(stream, length)` | `googleapis` | 上傳的內容；下載時從 `.stream` 讀 |
| `drive.DetailedApiRequestError` | `googleapis` | Drive 回傳的錯誤，有 `status`（例如 401、404）與 `message` |
| `http.ClientException` | `http` | 連線失敗等 HTTP 層的錯誤 |

- `File` 撞名：`dart:io` 的 `File` 是本機檔案，`drive.File` 是 Drive 的檔案資料，所以 `googleapis` 用 `as drive` 匯入
- `AccessCredentials` 只有 `AccessToken` 的 `type` 與 `data` 實際被用到（組出 `Authorization: Bearer <token>`）；其他欄位是給會自動更新 token 的用戶端用的，這裡只是為了符合型別而填

## 6. 錯誤轉換

**錯誤碼**

| 錯誤碼 | 「規則與細節規格」4.4 的訊息 |
|---|---|
| `network` | 請確認網路連線後再試 |
| `reauthRequired` | 請重新登入 |
| `failed` | 請稍後再試 |

「雲端備份是較新版本的 App 建立的」由 api 比對 `schemaVersion` 後判斷，不是儲存層的錯誤。

**轉換對照**

| 發生的情況 | 轉成 | `detail` |
|---|---|---|
| `AccountAuth` 拋 `reauthRequired` | `reauthRequired` | 沿用原本的 `detail` |
| `AccountAuth` 拋其他錯誤 | `failed` | 沿用原本的 `detail` |
| 自己拋的 `BackupStorageException` | 原樣拋出 | — |
| `AccessDeniedException`，或 `status` 是 401 的 `DetailedApiRequestError` | 呼叫 `_accountAuth.clearDriveAccessToken(accessToken: token)`（失敗時忽略），再拋 `reauthRequired` | 例外的訊息 |
| 其他 `DetailedApiRequestError`（403、404、5xx 等） | `failed` | 狀態碼與 `message` |
| `http.ClientException`、`SocketException` | `network` | 例外的訊息 |
| `download()` 時雲端沒有備份 | `failed` | 雲端沒有備份 |
| 屬性缺漏或格式不對 | `failed` | 哪個屬性有問題 |
| 讀寫本機檔案失敗、其他例外 | `failed` | 例外的訊息 |

- 401 通常帶有 `WWW-Authenticate` header，會以 `AccessDeniedException` 出現；缺少範圍的 403 也可能如此，同樣轉成 `reauthRequired`。實際出現哪一種，在實機確認第 9 步觀察
- 清 token 是為了讓手機的暫存不再回傳失效的 token；之後 `getDriveAccessToken()` 會因授權失效拋 `reauthRequired`，重新登入時會再跳同意畫面
- 清 token 失敗不能蓋掉原本的錯誤，所以失敗時忽略
- 不自動重試（4.4）
- 開發模式下印出原本的例外：`if (kDebugMode) debugPrint(...)`

## 7. 容易踩的地方

- `DriveApi` 要傳 `authClient`；傳 `_httpClient` 的話請求不會帶 token
- 關閉的是 `authClient`，不是 `_httpClient`（`closeUnderlyingClient` 用預設值 `false`）
- `files.update` 不能設 `parents`
- `files.list` 沒有指定 `$fields` 時，`appProperties` 不會回傳
- `files.get` 回傳 `Object`，要轉型成 `drive.Media`
- `AccessToken` 的 `expiry` 不是 UTC 會拋錯
- 401 時要把「同一個」token 交給 `clearDriveAccessToken()`，所以 token 要放在 `catch` 拿得到的地方
- `_run` 要先接住自己拋的 `BackupStorageException` 原樣拋出，否則會被後面的 `catch` 轉成別的錯誤

## 8. 測試範圍

由 Claude Code 撰寫，Claude 檢查並說明。

| 依賴 | 測試時注入 |
|---|---|
| `AccountAuth` | `FakeAccountAuth`（`test/fakes/`）：記錄呼叫、指定回傳的 token 或要拋的例外 |
| `http.Client` | `http` 套件的 `MockClient`：檢查請求內容，回傳假的 Drive 回應，或拋 `ClientException` |
| 檔名 | 測試用的檔名 |

| 方法 | 驗證項目 |
|---|---|
| 共通 | 請求帶著 `Authorization: Bearer <token>`；`AccountAuth` 的錯誤轉換 |
| `find()` | 查詢參數（`spaces`、檔名、排序、`fields`）；沒有檔案回傳 `null`；兩份時用第一筆；6 個屬性轉回型別；屬性缺漏或格式不對拋 `failed` |
| `upload()` | 沒有檔案時 POST 建立（`parents`、檔名、類型、6 個屬性的字串）；有的時候 PATCH 更新那個編號；檔案內容有送出 |
| `download()` | 用查到的編號下載，內容寫進 `destination`；雲端沒有時拋 `failed` |
| 錯誤 | 401 帶 `WWW-Authenticate` 與不帶兩種：都呼叫 `clearDriveAccessToken()`（同一個 token）並拋 `reauthRequired`；清 token 失敗仍拋 `reauthRequired`；403、404、500 拋 `failed` 且 `detail` 有狀態碼；`ClientException`、`SocketException` 拋 `network` |

`backupStorageProvider` 不寫測試；`FakeBackupStorage` 到 M2-5 再寫。

## 9. 實機確認

用暫時的測試畫面（登入、`find`、`upload`、`download` 四顆按鈕，結果與 `code`、`detail` 顯示在畫面上），上傳的是小的測試檔，不是真的資料庫。確認完移除。

| # | 版本 | 操作 | 預期結果 |
|---|---|---|---|
| 1 | debug | 登入，`find` | `null` |
| 2 | debug | `upload` | 成功 |
| 3 | debug | `find` | 屬性與上傳的值相同，`uploadedAt` 換算成當地時間後正確 |
| 4 | debug | `download` | 內容與上傳的檔案相同 |
| 5 | debug | 換內容再 `upload`，接著 `find`、`download` | `backupID` 變新的，下載到新的內容 |
| 6 | release（`flutter run --release`，先解除安裝 debug 版） | 登入，`find` | `null`（檔名不同） |
| 7 | release | `upload`、`find` | 成功 |
| 8 | release | 飛航模式，`find` | 記錄錯誤碼與 `detail`；預期 `network`，如果是 `failed` 代表錯誤發生在取 token 的階段，要回頭調整 |
| 9 | release | 關掉飛航模式，到 https://myaccount.google.com/connections 撤銷授權，`find` | `reauthRequired`，`detail` 顯示 token 被拒絕（記錄是 `AccessDeniedException` 還是 401 的 `DetailedApiRequestError`） |
| 10 | release | 再按一次 `find` | `reauthRequired`，`detail` 是「授權已失效」（暫存已清掉） |
| 11 | release | 登入，`find` | 跳出同意畫面；同意後查得到第 7 步的備份 |
