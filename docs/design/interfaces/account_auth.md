# AccountAuth

> 專案名稱：喵誌（MeowLog）
> 介面：`AccountAuth`（`interfaces/account_auth.dart`）
> 實作：`GoogleAccountAuth`（`api/google/google_account_auth.dart`）
> 最後修訂：2026/10/23（M2-7）
> 說明：帳號的身分確認與 Drive 授權。共通的說明見「介面」（docs/design/interfaces/README.md）。Google Cloud Console 的設定見「Google Cloud Console 設定」（docs/design/Google Cloud Console 設定.md）。
> 使用的 api：`SyncApi`（docs/design/api/sync.md）。`GoogleDriveBackupStorage` 也從建構子接收它（docs/design/interfaces/backup_storage.md）

---

## 介面（`AccountAuth`）

- 「已登入」：身分確認與 Drive 授權都完成才算。`signIn()` 一次做完兩步，授權失敗時清掉身分確認的狀態，因為帳號與同步畫面沒有「已登入但未授權」的版面，而且登入成功後要馬上檢查雲端
- 目前的帳號：以 `syncMetas.googleAccountEmail` 為準。App 啟動時不呼叫外部服務，因為未登入時要能完全離線使用，也不拖慢啟動。需要 Drive 時才由 `getDriveAccessToken(email:)` 恢復帳號、比對 email，再取得 token
- 方法與錯誤：

| 方法 | 作用 | 失敗時的錯誤碼 |
|---|---|---|
| `signIn()` | 顯示帳號選擇與同意畫面，回傳 email | `canceled`、`failed` |
| `signOut()` | 清掉這個 App 的登入狀態 | `failed` |
| `getDriveAccessToken(email:)` | 不需要使用者操作，取得 Drive 的 access token | `reauthRequired`（無法恢復帳號、帳號不一致、授權已失效）、`failed` |
| `clearDriveAccessToken(accessToken:)` | 清掉手機上暫存的 access token，不需要使用者操作。用在 Drive 回報 token 被拒絕時 | `failed` |

- 錯誤以 `AccountAuthException` 拋出，不直接拋 `ApiException`，由使用它的 api 轉成錯誤碼。`canceled` 只代表使用者在畫面上取消

## Google 的實作（`GoogleAccountAuth`）

- 使用 `google_sign_in` 7.x。它的 API 與舊版教學不同，要先 `initialize()` 再 `authenticate()`
- `signIn()` 依序呼叫 `authenticate()` 與 `authorizeScopes()`
- `getDriveAccessToken()` 依序呼叫 `attemptLightweightAuthentication()` 與 `authorizationForScopes()`
- `clearDriveAccessToken()` 呼叫 `GoogleSignIn` 本身的 `authorizationClient.clearAuthorizationToken()`，不經過帳號。因為清 token 只需要 token 字串，也就不必先恢復帳號
- 請求的範圍都是 `drive.appdata`
- `GoogleSignIn.instance` 整個 App 只能 `initialize()` 一次，所以只透過 `accountAuthProvider` 建立。第一次呼叫任一方法時才初始化，失敗時下次重試
- 套件的錯誤碼放在 `detail`。只有會顯示畫面的操作（`signIn()`），套件回報的 `canceled` 才轉成 `canceled`，其他操作一律轉成 `failed`
- `serverClientId` 與範圍 `googleDriveScopes` 寫成常數，放在 `api/google/google_oauth_config.dart`。範圍由 `GoogleAccountAuth` 與 `GoogleDriveBackupStorage` 共用。client ID 會被打包進 APK，不是祕密
- 實機確認時觀察到的行為：
  - Google Play 服務會在手機上暫存 access token（約 1 小時），所以離線時登入與取得 token 都可能成功，網路錯誤要到呼叫 Drive API 時才出現
  - 使用者撤銷授權後，M2-3 觀察到手機仍會回傳暫存的 token，要到呼叫 Drive API 被拒絕才知道已失效（處理方式見 docs/design/interfaces/backup_storage.md 的「Google Drive 的實作」）
  - M2-4 再確認撤銷授權時，`attemptLightweightAuthentication()` 跳出帳號選擇，選完後 `authorizationForScopes()` 回傳 `null`，由 `getDriveAccessToken()` 拋 `reauthRequired`，沒有呼叫到 Drive API。兩種情況最後都會回報「登入已失效」
  - `attemptLightweightAuthentication()` 平常會短暫顯示 Google 的「登入中」提示，不需要使用者操作。因為 `getDriveAccessToken()` 每次都呼叫它，M2-7 觀察到一次同步會出現 1～3 次（改善的方式見待辦事項「恢復帳號時的登入提示」）
