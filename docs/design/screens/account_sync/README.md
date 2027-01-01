# 帳號與同步（`account_sync`）

> 專案名稱：喵誌（MeowLog）
> 類別：`AccountSyncScreen`（`screens/account_sync_screen.dart`）
> 最後修訂：2026/10/23（M2-6）
> 說明：登入與登出 Google 帳號，以及手動同步資料。同步的判斷規則見「規則與細節規格」（docs/design/規則與細節規格.md）4.4；元件樣式（包括標題列）見「元件規格」（docs/design/元件規格.md）。
> 相關畫面：設定首頁（`settings`，docs/design/screens/settings/README.md）
> 使用的 api：`SyncApi`（docs/design/api/sync.md）的 `view`、`signIn`、`compareWithCloud`、`upload`、`restore`、`markSynced`、`hasUnsyncedChanges`、`signOut`
> 使用的元件：`GoogleSignInButton`、`SyncChoiceDialog`、`SyncingDialog`（docs/design/元件規格.md 的元件對照表）

---

## 1. 用途

登入 Google 帳號後，把資料備份到這個帳號專屬的雲端空間，換手機時登入同一個帳號就能取回。對應「產品定位與功能盤點」（docs/design/產品定位與功能盤點.md）的 F23 資料備份與同步。

**顯示的內容**
- 未登入：說明登入的用途，以及「使用 Google 帳戶登入」按鈕
- 已登入：目前登入的帳號、最後同步時間，以及「立即同步」按鈕

**使用者可以做的事**
- 登入：登入成功時檢查一次雲端，依「同步的判斷」上傳、還原，或請使用者選擇
- 立即同步：依「同步的判斷」上傳、還原，或請使用者選擇
- 登出：保留本機資料，回到未登入；有尚未同步的異動時，先提醒

## 2. 進入與離開

| 動作 | 結果 |
|---|---|
| 設定首頁（`settings`）點「帳號與同步」 | 進入 |
| 返回 | 回到設定首頁 |
| 同步中 | 不能離開；返回鍵與返回手勢無效 |

返回指標題列的返回箭頭與 Android 系統的返回鍵（或返回手勢），兩者行為相同。

**建構子**
- `AccountSyncScreen()`

## 3. 版面配置

**標題列**：`arrow_back` 與「帳號與同步」，右側沒有按鈕；沒有底部導覽列。

**內容**（畫面左右與上方邊距 lg（16dp），下方 xxl（32dp））

| | 未登入 | 已登入 |
|---|---|---|
| 「帳號」卡片 | 有 | 有 |
| 「同步」卡片 | 沒有 | 有，在「帳號」卡片下方，間隔 md（12dp） |

兩張都是區塊卡片（「元件規格」的「區塊卡片」），第一列高 48dp，左邊是區塊標題，右邊放動作按鈕。

**「帳號」卡片（未登入）**
- 第一列：「帳號」，右邊沒有按鈕
- 間隔 sm（8dp）：說明文字，`bodyLarge`、`onSurfaceVariant`：「登入 Google 帳號後，資料會備份到你的 Google 雲端空間，換手機時可以取回。未登入時，資料只存在這支手機。」
- 間隔 md（12dp）：Google 登入按鈕（`GoogleSignInButton`），216×48dp，在卡片內容裡水平置中

**「帳號」卡片（已登入）**
- 第一列：「帳號」，右邊是「登出」（`TextButton`、`primary`）
- 間隔 sm（8dp）：一列，`account_circle`（24dp、`onSurfaceVariant`），間隔 md（12dp），帳號的 email（`bodyLarge`、`onSurface`）
- email 只顯示一行，超出的部分以「…」省略

**「同步」卡片**
- 第一列：「同步」，右邊沒有按鈕
- 間隔 sm（8dp）：「最後同步時間」（`bodySmall`、`onSurfaceVariant`）
- 下一行：最後同步時間（`bodyLarge`、`onSurface`），格式 `yyyy/MM/dd HH:mm`，以手機的時區顯示；還沒同步過時顯示「尚未同步」
- 間隔 md（12dp）：「立即同步」（`FilledButton`），寬度撐滿卡片內容

**同步確認對話框**（`SyncChoiceDialog`，樣式見「元件規格」）
- 標題：「要使用哪一份資料？」
- 內文：「這支手機和雲端備份的資料不同。請選擇要保留的一份，另一份會被覆蓋，**無法復原**。」
- 兩張選項卡片：

| | 雲端備份 | 這支手機 |
|---|---|---|
| 標題 | 雲端備份 | 這支手機 |
| 時間的標籤 | 上傳時間 | 最後修改 |
| 時間 | 備份檔的上傳時間 | 本機資料的最後修改時間 |
| 數量 | 貓 N 隻 | 貓 N 隻 |

- 時間的格式與「尚未修改」見「元件規格」的「同步確認對話框」
- 貓的數量包括已封存的貓
- 開啟時兩張都不選取；按鈕「取消」「確定」，都是 `primary`，選取其中一張前「確定」停用

**同步中對話框**（`SyncingDialog`，樣式見「元件規格」）：轉圈的進度圖示與「同步中」，沒有標題與按鈕，無法關閉。

**還原完成對話框**（確認對話框，「元件規格」的「確認對話框」）
- 標題：「已還原備份」
- 內文：「已還原 2026/10/12 21:05 上傳的備份。」
- 按鈕：「確定」（`primary`）

**登出前提醒**（確認對話框）
- 標題：「有尚未同步的異動」
- 內文：「登出後不會上傳這些異動。要保留這些異動，請先按「立即同步」再登出。」
- 按鈕：「取消」「直接登出」，都是 `primary`

## 4. 狀態

| 狀態 | 差異 |
|---|---|
| 未登入 | 只有「帳號」卡片，內有說明與 Google 登入按鈕 |
| 已登入，還沒同步過 | 兩張卡片；最後同步時間顯示「尚未同步」 |
| 已登入，同步過 | 兩張卡片；最後同步時間顯示時間 |
| 同步中 | 在目前畫面上顯示同步中對話框 |
| 同步確認 | 在目前畫面上顯示同步確認對話框 |

- 「還沒同步過」與「同步過」只有時間的文字不同，位置相同，第一次同步完成時版面不會跳動
- 未登入與已登入的「帳號」標題位置相同

## 5. 互動與邏輯

**登入**
- 按 Google 登入按鈕，呼叫 `SyncApi.signIn()`，開啟 Google 的帳號選擇畫面
- 登入成功：切換成已登入的版面，接著依下方「同步」處理
- 使用者關掉帳號選擇畫面（`SyncErrorCode.signInCanceled`）：維持未登入，不顯示提示
- 登入失敗（其他錯誤）：SnackBar「登入失敗，請稍後再試」，維持未登入

**同步**（按「立即同步」，或登入成功後）
- 從檢查雲端開始就顯示同步中對話框。需要使用者選擇時，先關閉同步中對話框，再顯示同步確認對話框
- 先呼叫 `SyncApi.compareWithCloud()`，依回傳的建議的動作處理（判斷規則見「規則與細節規格」4.4「同步的判斷」）：

| 建議的動作 | 畫面的處理 |
|---|---|
| `SuggestedSyncAction.upload` | 呼叫 `SyncApi.upload()`，完成後 SnackBar「同步完成」 |
| `SuggestedSyncAction.none` | 呼叫 `SyncApi.markSynced()`，完成後 SnackBar「同步完成」 |
| `SuggestedSyncAction.restore` | 呼叫 `SyncApi.restore()`，完成後顯示還原完成對話框 |
| `SuggestedSyncAction.choose` | 見下方「同步確認」 |

- 呼叫 `SyncApi.upload()`、`SyncApi.restore()`、`SyncApi.markSynced()` 時，參數 `expectedCloudBackupID` 傳 `SyncApi.compareWithCloud()` 回傳的雲端的 `backupID`
- 還原完成對話框的時間，是 `SyncApi.compareWithCloud()` 回傳的雲端備份的上傳時間
- 成功後呼叫 `SyncApi.view()` 重新讀取，最後同步時間跟著更新

**同步確認**
- 選「雲端備份」並按「確定」：顯示同步中對話框，呼叫 `SyncApi.restore()`。完成後顯示還原完成對話框
- 選「這支手機」並按「確定」：顯示同步中對話框，呼叫 `SyncApi.upload()`。完成後 SnackBar「同步完成」
- 按「取消」：維持登入，不同步，不顯示提示。之後按「立即同步」時再判斷一次

**同步失敗**
- 關閉同步中對話框，SnackBar「同步失敗，」再加上以下其中一種訊息
- 本機與雲端的資料都維持原狀，最後同步時間不變，不自動重試
- 登入時的檢查失敗：維持登入，最後同步時間維持「尚未同步」

| 錯誤碼 | 原因 | 訊息 |
|---|---|---|
| `SyncErrorCode.network` | 沒有網路 | 請確認網路連線後再試 |
| `SyncErrorCode.reauthRequired` | 登入已失效 | 請重新登入 |
| `SyncErrorCode.newerVersion` | 雲端備份是較新版本的 App 建立的 | 請先更新 App |
| `SyncErrorCode.comparisonOutdated`、其他錯誤 | 比較之後雲端或本機已經改變，或其他錯誤 | 請稍後再試 |

- 「請重新登入」：使用者要先按「登出」，再重新登入。因為已登入時不能再登入（`SyncErrorCode.alreadySignedIn`）

**登出**
- 按「登出」時，先呼叫 `SyncApi.hasUnsyncedChanges()` 判斷有沒有尚未同步的異動
- 沒有尚未同步的異動：直接呼叫 `SyncApi.signOut()`，不另外確認
- 有尚未同步的異動：先顯示登出前提醒。按「直接登出」才呼叫 `SyncApi.signOut()`，按「取消」關閉提醒，留在這個畫面
- 登出後：保留本機資料，清除同步狀態（目前登入的帳號、雲端備份檔、最後同步時間等），切換成未登入的版面
- 登出失敗（`SyncApi.hasUnsyncedChanges()` 或 `SyncApi.signOut()` 失敗）：SnackBar「登出失敗，請稍後再試」，維持已登入。`SyncApi.hasUnsyncedChanges()` 失敗時不登出，因為判斷不出有沒有尚未同步的異動

## 6. 截圖

| 檔案 | 畫面 |
|---|---|
| `account_sync_signed_out_light.png`、`account_sync_signed_out_dark.png` | 未登入 |
| `account_sync_light.png`、`account_sync_dark.png` | 已登入，同步過 |
| `account_sync_choice_light.png`、`account_sync_choice_dark.png` | 同步確認對話框（選取「雲端備份」） |
| `account_sync_syncing_light.png`、`account_sync_syncing_dark.png` | 同步中對話框 |

以下沒有截圖，以本文件為準：已登入但還沒同步過、同步確認對話框未選取的狀態、還原完成對話框、登出前提醒、SnackBar。

## 7. 截圖與規格的已知差異

- 卡片：亮色截圖的底色是 `surfaceContainer`；深色截圖的外框是 30% 透明度的 `outlineVariant`。以「元件規格」的「卡片」為準
- 「登出」：截圖貼齊卡片右側內距；`TextButton` 本身有左右內距，點擊區域至少 48×48dp，實作時文字會稍微往左
- 同步確認對話框（亮色）：未選取卡片的外框用了 `outlineVariant`，規格為 `outline`
- 同步確認對話框（深色）：「無法復原」的顏色變成 `onSurface`，規格只加粗，顏色維持 `onSurfaceVariant`
- 對話框：亮色截圖有明顯的陰影，實作使用 Flutter 的預設
- 同步中對話框：進度圖示的線寬是 3dp，Flutter 的預設為 4dp
- 亮色 `primary` 的色值為 `#3A627C`，規格為 `#3F5F77`；深色截圖的 `primary` 比實作淺（Stitch 的深色模式會另取 seed 重新推算）
- 深色的未登入截圖（`account_sync_signed_out_dark.png`）：Google 登入按鈕比規格大，寬度幾乎撐滿卡片。以「元件規格」的「Google 登入按鈕」為準
- 說明文字的斷行位置會依實機的字型與寬度不同
- 截圖上方的狀態列是 Stitch 加的示意
