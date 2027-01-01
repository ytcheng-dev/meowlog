# Google Cloud Console 設定

> 專案名稱：喵誌（MeowLog）
> 最後修訂：2026/10/23（M2-7）
> 說明：喵誌使用的 Google Cloud 專案與 OAuth 用戶端的設定（M2-3）。`AccountAuth`、`BackupStorage` 的 Google 實作都依賴這些設定（docs/design/interfaces/account_auth.md、docs/design/interfaces/backup_storage.md）。

---

- 專案 `meowlog`（專案 ID `meowlog-511702`）
- 不開通免費試用與帳單，用到的服務都不收費
- 啟用 Google Drive API
- OAuth 同意畫面（Google Auth Platform）
  - App 名稱「喵誌」
  - 對象 External
  - 發布狀態「測試」，測試使用者在 Audience 頁面新增（上限 100 個）
  - Data Access 宣告 `drive.appdata`（非敏感範圍）
  - 測試模式下，授權在同意後 7 天失效。因為喵誌要求了 `drive.appdata`，不在「只要求名稱、email、個人資料」的例外裡
- OAuth 用戶端：同一個專案裡的用戶端，Google 視為同一組

| 用戶端 | 類型 | 填的內容 | 作用 |
|---|---|---|---|
| meowlog android debug | Android | 套件名稱 `com.ytc.meowlog`、debug 金鑰的 SHA-1 | 讓 Google 確認請求來自用這把金鑰簽章的喵誌。程式碼不用填 |
| meowlog android release | Android | 套件名稱 `com.ytc.meowlog`、release 金鑰的 SHA-1 | 同上 |
| meowlog web application | Web 應用程式 | 只有名稱 | client ID 填進 `serverClientId`，作為 ID token 的收件人。喵誌沒有伺服器，不使用 client secret |

- SHA-1 的取得：在 `app/android` 執行 `.\gradlew signingReport`，看 `:app` 的 debug、release 兩段。debug 金鑰每台電腦不同，在其他電腦開發時，要再加一筆 Android 用戶端
- Console 的設定修改後，可能要幾分鐘到幾小時才生效

## 轉成正式模式

尚未執行，預計在 MVP 交給朋友之前執行（待辦事項「OAuth 同意畫面轉成正式模式」）。

**為什麼要轉**
- 交給朋友之後，測試模式的兩個限制會造成困擾（見上方「OAuth 同意畫面」）
  - 只有測試使用者清單上的帳號能登入
  - 大約每週要重新授權一次

**需不需要送審**
- 不需要。因為喵誌只要求非敏感範圍 `drive.appdata`，而且是少於 100 位使用者的個人使用
- 「未經驗證的應用程式」警告與使用者人數上限，只針對要求敏感或受限範圍的 App
- 使用者超過 100 位時，就要送驗證

**步驟**
1. 在 Google Auth Platform 的「目標對象」（Audience）按「發布應用程式」（Publish app），確認後發布狀態改成「正式版」（In production）
2. 用一個不在測試使用者清單上的帳號實際登入，確認同意畫面的樣子，以及有沒有出現警告

**還沒確認的事**（轉換時確認，再更新這一段）
- 沒有上傳標誌、也沒有做品牌驗證時，同意畫面怎麼顯示 App 名稱。官方文件只說名稱與標誌「可能需要驗證後才會顯示」
- 已經同意過的帳號會不會受影響。OAuth 用戶端與 client ID 都不變，預期不受影響，但官方文件沒有明確說明

**資料來源**（2026/10/23 查證）
- `drive.appdata` 是非敏感範圍：https://developers.google.com/workspace/drive/api/guides/api-specific-auth
- 測試模式的 refresh token 7 天到期與例外：https://developers.google.com/identity/protocols/oauth2
- 不需要驗證的情況（少於 100 位使用者的個人使用）：https://support.google.com/cloud/answer/13464323
- 發布狀態與名稱、標誌的驗證：https://support.google.com/cloud/answer/15549945
- 什麼時候需要驗證、未經驗證的警告：https://support.google.com/cloud/answer/7454865
