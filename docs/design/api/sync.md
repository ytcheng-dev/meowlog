# SyncApi

> 專案名稱：喵誌（MeowLog）
> 類別：`SyncApi`（`api/sync_api.dart`）
> 最後修訂：2026/10/23（M2-6）
> 說明：帳號與同步的 api，給前端（畫面）使用。通則見「entity 與 api 規範」（docs/design/entity與api規範.md）。行為規則見「規則與細節規格」（docs/design/規則與細節規格.md）4.4。同步的實作機制見「技術選型與架構」（docs/design/技術選型與架構.md）。三個介面見「介面」（docs/design/interfaces/README.md）。使用的 entity 見 `SyncMetaEntity`（docs/design/entity/sync_meta.md）、`CatEntity`（docs/design/entity/cat.md）、`DatabaseInfoEntity`（docs/design/entity/database_info.md）。輸出的 model 欄位見「model 查表」（docs/design/models.md）。
> 使用的畫面：帳號與同步（`account_sync`，docs/design/screens/account_sync/README.md）

---

# 第一部分：使用方式

給呼叫 `SyncApi` 的一方：有哪些方法、怎麼呼叫、回傳什麼、可能拋出哪些錯誤碼。

## 快速查表

上傳指本機 → 雲端，還原指雲端 → 本機。

| 方法 | 用途 |
|---|---|
| `view` | 讀取同步狀態 |
| `signIn` | 登入 Google 帳號 |
| `compareWithCloud` | 比較本機與雲端備份，算出建議的動作。不上傳、不還原、不寫入任何資料 |
| `upload` | 上傳 |
| `restore` | 還原 |
| `markSynced` | 兩邊都沒有變動時，只更新最後同步時間 |
| `hasUnsyncedChanges` | 判斷本機有沒有尚未同步的變動 |
| `signOut` | 登出，清除同步狀態 |

## 用詞

| 用詞 | 意思 |
|---|---|
| 同步 | 從 `SyncApi.compareWithCloud()` 開始，依建議的動作上傳、還原或只更新最後同步時間的整個過程 |
| 已登入 | `syncMetas.googleAccountEmail` 不是 null。從來沒有登入過，或已經登出時，這個欄位都是 null |
| 建議的動作 | `SyncApi.compareWithCloud()` 依「同步的判斷」算出的結果，是 enum `SuggestedSyncAction` 的值（定義見「回傳值的類別」）。最後要不要照做，由呼叫的一方決定 |
| 雲端的 `backupID` | 雲端備份的屬性 `BackupProperties.backupID`。和本機記錄的 `syncMetas.lastBackupID` 是不同的東西 |
| 期望的雲端 `backupID` | `SyncApi.compareWithCloud()` 回傳的雲端的 `backupID`（`SyncComparison.cloud.backupID`）。呼叫 `SyncApi.upload()`、`SyncApi.restore()`、`SyncApi.markSynced()` 時以參數 `expectedCloudBackupID` 傳回來，用來確認比較之後雲端沒有被換掉 |

## 同步的建議呼叫順序

使用者按「立即同步」時，以及 `SyncApi.signIn()` 成功之後：

1. 呼叫 `SyncApi.compareWithCloud()`
2. 依建議的動作：
   - `SuggestedSyncAction.upload`：呼叫 `SyncApi.upload()`
   - `SuggestedSyncAction.restore`：呼叫 `SyncApi.restore()`
   - `SuggestedSyncAction.none`：呼叫 `SyncApi.markSynced()`
   - `SuggestedSyncAction.choose`：請使用者選擇。保留雲端備份就呼叫 `SyncApi.restore()`，保留這支手機就呼叫 `SyncApi.upload()`
3. 成功之後呼叫 `SyncApi.view()`，重新讀取同步狀態

## 方法

### `view`

#### 方法說明

讀取同步狀態。

```dart
Future<SyncMeta> view()
```

#### 輸入參數

無。

#### 輸出參數

`Future<SyncMeta>`，那一筆的 `SyncMeta`（model 欄位見 docs/design/models.md）。

判斷有沒有尚未同步的變動，用 `SyncApi.hasUnsyncedChanges()`，不要自己比較 `SyncMeta.localModifiedAt` 和 `SyncMeta.lastSyncedAt`。

#### 錯誤

錯誤碼的說明見「錯誤碼總表」。

| 錯誤碼 |
|---|
| `CommonErrorCode.internal` |

### `signIn`

#### 方法說明

登入 Google 帳號，成功後把帳號寫入 `syncMetas.googleAccountEmail`。不包含同步。結果只有兩種：完全登入，或完全沒有登入。

```dart
Future<String> signIn()
```

#### 輸入參數

無。

#### 輸出參數

`Future<String>`，登入的帳號的 email。

#### 錯誤

錯誤碼的說明見「錯誤碼總表」。

| 錯誤碼 |
|---|
| `SyncErrorCode.alreadySignedIn` |
| `SyncErrorCode.signInCanceled` |
| `CommonErrorCode.internal` |

### `compareWithCloud`

#### 方法說明

查詢雲端備份、讀取本機的同步狀態，依「同步的判斷」算出建議的動作。不上傳、不還原，也不寫入任何資料。

```dart
Future<SyncComparison> compareWithCloud()
```

#### 輸入參數

無。

#### 輸出參數

`Future<SyncComparison>`，欄位見「回傳值的類別」。不論建議的動作是哪一個，三個欄位都會回傳。

#### 錯誤

錯誤碼的說明見「錯誤碼總表」。

| 錯誤碼 |
|---|
| `SyncErrorCode.notSignedIn` |
| `SyncErrorCode.network` |
| `SyncErrorCode.reauthRequired` |
| `SyncErrorCode.newerVersion` |
| `CommonErrorCode.internal` |

### `upload`

#### 方法說明

上傳本機資料庫的快照，覆蓋雲端備份。雲端沒有備份時建立一份。

```dart
Future<void> upload({required String? expectedCloudBackupID})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `expectedCloudBackupID` | `String?` | 必填。期望的雲端 `backupID`。雲端沒有備份時傳 null |

#### 輸出參數

`Future<void>`，完成時沒有回傳值。

#### 錯誤

錯誤碼的說明見「錯誤碼總表」。

| 錯誤碼 |
|---|
| `SyncErrorCode.notSignedIn` |
| `SyncErrorCode.network` |
| `SyncErrorCode.reauthRequired` |
| `SyncErrorCode.comparisonOutdated` |
| `SyncErrorCode.newerVersion` |
| `CommonErrorCode.internal` |

### `restore`

#### 方法說明

下載雲端備份，取代本機資料庫。

```dart
Future<void> restore({required String expectedCloudBackupID})
```

還原會換掉本機資料庫，`SyncApi` 的實例也會重建。還原之後要重新取得 `SyncApi`，不要沿用還原前的實例。

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `expectedCloudBackupID` | `String` | 必填。期望的雲端 `backupID` |

#### 輸出參數

`Future<void>`，完成時沒有回傳值。還原的備份的上傳時間，是 `SyncApi.compareWithCloud()` 回傳的 `SyncComparison.cloud.uploadedAt`。

#### 錯誤

錯誤碼的說明見「錯誤碼總表」。

| 錯誤碼 |
|---|
| `SyncErrorCode.notSignedIn` |
| `SyncErrorCode.network` |
| `SyncErrorCode.reauthRequired` |
| `SyncErrorCode.comparisonOutdated` |
| `SyncErrorCode.newerVersion` |
| `CommonErrorCode.internal` |

### `markSynced`

#### 方法說明

本機與雲端都沒有變動時，不傳輸，只更新最後同步時間。

```dart
Future<void> markSynced({required String expectedCloudBackupID})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `expectedCloudBackupID` | `String` | 必填。期望的雲端 `backupID` |

#### 輸出參數

`Future<void>`，完成時沒有回傳值。

#### 錯誤

錯誤碼的說明見「錯誤碼總表」。

| 錯誤碼 |
|---|
| `SyncErrorCode.notSignedIn` |
| `SyncErrorCode.network` |
| `SyncErrorCode.reauthRequired` |
| `SyncErrorCode.comparisonOutdated` |
| `CommonErrorCode.internal` |

### `hasUnsyncedChanges`

#### 方法說明

判斷本機有沒有尚未同步到雲端的變動，例如用在登出前的提醒。只讀本機，不連網，也不檢查是否登入。

```dart
Future<bool> hasUnsyncedChanges()
```

不需要登入，因為這個問題只跟本機有關。未登入時，`syncMetas.lastSyncedAt` 是 null，所以本機改過任何東西就會回傳 `true`。

#### 輸入參數

無。

#### 輸出參數

`Future<bool>`，本機有變動時是 `true`。

#### 錯誤

錯誤碼的說明見「錯誤碼總表」。

| 錯誤碼 |
|---|
| `CommonErrorCode.internal` |

### `signOut`

#### 方法說明

登出。保留本機資料，清除同步狀態。本機有尚未同步的變動時要不要先提醒，由呼叫的一方用 `SyncApi.hasUnsyncedChanges()` 判斷，`signOut()` 不檢查。

```dart
Future<void> signOut()
```

#### 輸入參數

無。

#### 輸出參數

`Future<void>`，完成時沒有回傳值。

#### 錯誤

錯誤碼的說明見「錯誤碼總表」。

| 錯誤碼 |
|---|
| `SyncErrorCode.notSignedIn` |
| `CommonErrorCode.internal` |

## 回傳值的類別

放在 `api/sync_api.dart`，由它匯出。

### `SyncComparison`

`SyncApi.compareWithCloud()` 的回傳值。

| 欄位 | 型別 | 說明 |
|---|---|---|
| `suggestedAction` | `SuggestedSyncAction` | 建議的動作 |
| `local` | `LocalSyncSummary` | 本機摘要 |
| `cloud` | `CloudBackupSummary?` | 雲端備份摘要。雲端沒有備份時是 null |

### `SuggestedSyncAction`（enum）

| 值 | 意思 | 呼叫的一方接著呼叫 |
|---|---|---|
| `upload` | 上傳 | `SyncApi.upload()` |
| `restore` | 還原 | `SyncApi.restore()` |
| `none` | 兩邊都沒有變動，不傳輸 | `SyncApi.markSynced()` |
| `choose` | 請使用者選擇要保留哪一份 | 依使用者的選擇，呼叫 `SyncApi.upload()` 或 `SyncApi.restore()` |

### `LocalSyncSummary`

| 欄位 | 型別 | 說明 |
|---|---|---|
| `localModifiedAt` | `DateTime?` | 本機最後修改時間，UTC。null 表示安裝後還沒有任何變動 |
| `catCount` | `int` | 貓的數量，包括已封存的貓 |

### `CloudBackupSummary`

不直接回傳 `BackupProperties`，因為它是 api 和備份介面之間的型別，呼叫 api 的一方不直接使用介面。

| 欄位 | 型別 | 說明 |
|---|---|---|
| `backupID` | `String` | 雲端的 `backupID`。呼叫 `SyncApi.upload()`、`SyncApi.restore()`、`SyncApi.markSynced()` 時，當成參數 `expectedCloudBackupID` 傳回 |
| `uploadedAt` | `DateTime` | 上傳時間，UTC。是上傳那台裝置的時鐘，只用來顯示，不用來比較先後 |
| `catCount` | `int` | 上傳時貓的數量，包括已封存的貓 |

## 錯誤碼總表

### `SyncErrorCode`

| 錯誤碼 | 說明 |
|---|---|
| `notSignedIn` | 必須先登入 |
| `alreadySignedIn` | 已登入時不可再登入，要換帳號請先登出 |
| `signInCanceled` | 使用者取消了登入（關掉帳號選擇畫面，或拒絕 Drive 授權） |
| `network` | 沒有網路，無法連線到雲端 |
| `reauthRequired` | 登入已失效，必須先登出再重新登入 |
| `newerVersion` | 雲端備份是較新版本的 App 建立的，必須先更新 App |
| `comparisonOutdated` | 呼叫 `SyncApi.compareWithCloud()` 之後雲端或本機已經改變，必須重新呼叫 `SyncApi.compareWithCloud()` |

`CommonErrorCode` 見「entity 與 api 規範」第 4 段。

# 第二部分：實作

給實作與維護 `SyncApi` 的人：設計的理由、判斷規則、每個方法的處理流程與錯誤的轉換。

## 設計

**分工**
- `SyncApi.compareWithCloud()` 只比較、不執行。上傳、還原、只更新最後同步時間各自是一個方法，由呼叫的一方依建議的動作呼叫
- `SyncApi.signIn()` 只登入，不包含同步
- 每個方法都能脫離畫面的情境獨立成立（「entity 與 api 規範」第 3 段的設計原則）。所以 `SyncApi.upload()`、`SyncApi.restore()`、`SyncApi.markSynced()` 不假設呼叫的一方先呼叫過 `SyncApi.compareWithCloud()`，執行前自己重新檢查

**依賴**（從建構子傳入）

| 依賴 | 用途 |
|---|---|
| `SyncMetaEntity` | 讀寫同步狀態。那一筆的 `syncMetaID` 固定是 1，由 `SyncApi` 傳入 |
| `CatEntity` | 用 `CatEntity.list()` 的長度算出貓的數量（包括已封存的貓） |
| `DatabaseInfoEntity` | 取得 App 的 `schemaVersion` |
| `AccountAuth` | 登入與登出 |
| `BackupStorage` | 查詢、上傳、下載雲端備份 |
| `LocalDatabaseFile` | 快照與還原 |

**時間與 `backupID`**
- 時間一律用 `clock.now().toUtc()`。測試時用 `clock` 套件的 `withClock` 固定
- 新的 `backupID` 用 `uuid` 套件的 `const Uuid().v4()` 產生。測試時比對上傳的 `backupID` 與寫入的 `syncMetas.lastBackupID` 相同，以及兩次上傳的 `backupID` 不同

## 同步的判斷

**條件**

| 條件 | 判斷方式 |
|---|---|
| 雲端沒有備份 | `BackupStorage.find()` 回傳 null |
| 這個帳號還沒同步過 | `syncMetas.lastBackupID` 是 null |
| 本機有變動 | `syncMetas.localModifiedAt` 不是 null，而且 `syncMetas.lastSyncedAt` 是 null 或比 `syncMetas.localModifiedAt` 早 |
| 雲端有變動 | 雲端的 `backupID` 和 `syncMetas.lastBackupID` 不同 |
| 雲端備份是較新版本的 App 建立的 | 雲端的 `BackupProperties.schemaVersion` 比 App 的 `schemaVersion` 大 |

兩個時間讀成 `DateTime` 後在 Dart 比較（「技術選型與架構」的「本機變動的判斷」）。

**建議的動作**（依表格由上往下，符合的第一列就是結果）

| 雲端 | 這個帳號 | 本機變動 | 雲端變動 | 建議的動作 |
|---|---|---|---|---|
| 沒有備份 | 不論 | 不論 | — | `SuggestedSyncAction.upload` |
| 有備份 | 還沒同步過 | 不論 | — | `SuggestedSyncAction.choose` |
| 有備份 | 已同步過 | 沒有 | 沒有 | `SuggestedSyncAction.none` |
| 有備份 | 已同步過 | 有 | 沒有 | `SuggestedSyncAction.upload` |
| 有備份 | 已同步過 | 沒有 | 有 | `SuggestedSyncAction.restore` |
| 有備份 | 已同步過 | 有 | 有 | `SuggestedSyncAction.choose` |

雲端備份是較新版本的 App 建立的時候，不算出建議的動作。因為不論上傳或還原都不應該進行：還原的話，App 讀不了較新的格式。上傳的話，會用舊的格式覆蓋較新版本的 App 上傳的備份。

## 處理流程

每個方法的處理流程依順序執行。「錯誤」是這一步拋出的錯誤碼，空著代表這一步不會拋出特定的錯誤碼。呼叫介面的那一步，列出介面的例外轉換後的錯誤碼（見「錯誤的轉換」）。每一步都可能拋出 `CommonErrorCode.internal`（例如 entity 拋出的例外），表格只列有特定情境的。錯誤碼的說明見「錯誤碼總表」。

### `view`

| 順序 | 處理 | 錯誤 |
|---|---|---|
| 1 | 用 `SyncMetaEntity.query()` 讀取那一筆。那一筆在建立資料庫時就寫入，一定存在 | 查不到時 `CommonErrorCode.internal` |

### `signIn`

| 順序 | 處理 | 錯誤 |
|---|---|---|
| 1 | 用 `SyncMetaEntity.query()` 讀取那一筆 | 查不到時 `CommonErrorCode.internal` |
| 2 | 確認未登入 | `SyncErrorCode.alreadySignedIn` |
| 3 | 呼叫 `AccountAuth.signIn()`，顯示 Google 的帳號選擇與同意畫面 | 使用者取消時 `SyncErrorCode.signInCanceled`，其他失敗時 `CommonErrorCode.internal`（錯誤的轉換） |
| 4 | 用 `SyncMetaEntity.update()` 寫入 `syncMetas.googleAccountEmail`。影響筆數必須是 1 | 寫入失敗或影響筆數不是 1 時，呼叫 `AccountAuth.signOut()` 回復 Google 那一邊的登入狀態（回復也失敗時忽略），再拋 `CommonErrorCode.internal` |

### `compareWithCloud`

| 順序 | 處理 | 錯誤 |
|---|---|---|
| 1 | 用 `SyncMetaEntity.query()` 讀取那一筆 | 查不到時 `CommonErrorCode.internal` |
| 2 | 確認已登入 | `SyncErrorCode.notSignedIn` |
| 3 | 用 `BackupStorage.find()` 查詢雲端備份 | `SyncErrorCode.network`、`SyncErrorCode.reauthRequired`（錯誤的轉換） |
| 4 | 確認雲端備份不是較新版本的 App 建立的 | `SyncErrorCode.newerVersion` |
| 5 | 用 `CatEntity.list()` 算出貓的數量 | |
| 6 | 依「同步的判斷」算出建議的動作 | |

### `upload`

| 順序 | 處理 | 錯誤 |
|---|---|---|
| 1 | 用 `SyncMetaEntity.query()` 讀取那一筆 | 查不到時 `CommonErrorCode.internal` |
| 2 | 確認已登入 | `SyncErrorCode.notSignedIn` |
| 3 | 用 `BackupStorage.find()` 查詢雲端備份 | `SyncErrorCode.network`、`SyncErrorCode.reauthRequired`（錯誤的轉換） |
| 4 | 確認雲端的 `backupID` 等於參數 `expectedCloudBackupID`。雲端沒有備份時，雲端的 `backupID` 視為 null | `SyncErrorCode.comparisonOutdated` |
| 5 | 確認雲端備份不是較新版本的 App 建立的 | `SyncErrorCode.newerVersion` |
| 6 | 用 `CatEntity.list()` 算出貓的數量 | |
| 7 | 取得現在的時間，產生新的 `backupID` | |
| 8 | 用 `LocalDatabaseFile.withSnapshot()` 產生快照，在它的 `action` 裡用 `BackupStorage.upload()` 上傳，附上下方的屬性  `SyncErrorCode.network`、`SyncErrorCode.reauthRequired`（錯誤的轉換） |
| 9 | 用 `SyncMetaEntity.update()` 寫入 `syncMetas.lastSyncedAt`（第 7 步的時間）、`syncMetas.lastBackupID`（第 7 步的 `backupID`）。`syncMetas.localModifiedAt` 不變。影響筆數必須是 1 | 影響筆數不是 1 時 `CommonErrorCode.internal` |

上傳的屬性（`BackupProperties`）：

| 屬性 | 值 |
|---|---|
| `formatVersion` | 1 |
| `schemaVersion` | App 的 `schemaVersion` |
| `backupID` | 第 7 步產生的值 |
| `uploadedAt` | 第 7 步的時間 |
| `catCount` | 第 6 步的數量 |

- 貓的數量在快照之前算。因為同步中對話框擋住操作，第 6 步到第 8 步之間不會有新的變動，所以數量和快照的內容一致
- `BackupProperties.uploadedAt` 和 `syncMetas.lastSyncedAt` 用同一個時間，代表「快照的內容是這個時間點的本機資料」
- 第 8 步上傳成功、第 9 步寫入失敗時，雲端已經是新的備份，本機的 `syncMetas.lastBackupID` 卻是舊的。下次比較時會判斷成雲端有變動，建議還原或請使用者選擇。還原的內容就是這支手機剛上傳的資料，所以不會遺失資料

### `restore`

| 順序 | 處理 | 錯誤 |
|---|---|---|
| 1 | 用 `SyncMetaEntity.query()` 讀取那一筆 | 查不到時 `CommonErrorCode.internal` |
| 2 | 確認已登入 | `SyncErrorCode.notSignedIn` |
| 3 | 用 `BackupStorage.find()` 查詢雲端備份 | `SyncErrorCode.network`、`SyncErrorCode.reauthRequired`（錯誤的轉換） |
| 4 | 確認雲端有備份，而且雲端的 `backupID` 等於參數 `expectedCloudBackupID` | `SyncErrorCode.comparisonOutdated` |
| 5 | 確認雲端備份不是較新版本的 App 建立的 | `SyncErrorCode.newerVersion` |
| 6 | 取得現在的時間，作為還原的時間 | |
| 7 | 呼叫 `LocalDatabaseFile.restore()`，參數 `download` 呼叫 `BackupStorage.download()`，參數 `googleAccountEmail` 是目前的帳號，參數 `backupID` 是參數 `expectedCloudBackupID`，參數 `restoredAt` 是第 6 步的時間  `SyncErrorCode.network`、`SyncErrorCode.reauthRequired`、`SyncErrorCode.newerVersion`（錯誤的轉換） |

- `syncMetas` 由 `LocalDatabaseFile.restore()` 在暫存檔上改寫，`SyncApi` 不另外更新
- 第 7 步之後，同一次呼叫裡不再使用手上的 entity。因為還原會作廢 `appDatabaseProvider`，手上的 entity 綁定的是已關閉的舊本機資料庫

#### 限制

第 4 步確認之後，到第 7 步下載之間，如果別台裝置剛好上傳了新的備份，下載到的會是新的那一份，但本機記錄的 `syncMetas.lastBackupID` 是舊的。下次比較時會判斷成雲端有變動，建議再還原一次，不會遺失資料。這段時間只有幾秒，不另外處理。

### `markSynced`

寫入最後同步時間等於宣告「兩邊一致」，所以執行前重新依「同步的判斷」確認。

| 順序 | 處理 | 錯誤 |
|---|---|---|
| 1 | 用 `SyncMetaEntity.query()` 讀取那一筆 | 查不到時 `CommonErrorCode.internal` |
| 2 | 確認已登入 | `SyncErrorCode.notSignedIn` |
| 3 | 用 `BackupStorage.find()` 查詢雲端備份 | `SyncErrorCode.network`、`SyncErrorCode.reauthRequired`（錯誤的轉換） |
| 4 | 確認雲端有備份，而且雲端的 `backupID` 等於參數 `expectedCloudBackupID` | `SyncErrorCode.comparisonOutdated` |
| 5 | 依「同步的判斷」重新算出建議的動作，確認是 `SuggestedSyncAction.none` | `SyncErrorCode.comparisonOutdated` |
| 6 | 用 `SyncMetaEntity.update()` 寫入 `syncMetas.lastSyncedAt`（現在的時間）。影響筆數必須是 1 | 影響筆數不是 1 時 `CommonErrorCode.internal` |

不檢查雲端備份是否為較新版本的 App 建立的。因為第 5 步成立時，雲端的 `backupID` 等於 `syncMetas.lastBackupID`，代表雲端那一份就是這支手機上傳或還原的，版本不會比 App 新。

### `hasUnsyncedChanges`

| 順序 | 處理 | 錯誤 |
|---|---|---|
| 1 | 用 `SyncMetaEntity.query()` 讀取那一筆 | 查不到時 `CommonErrorCode.internal` |
| 2 | 依「同步的判斷」的「本機有變動」判斷 | |

### `signOut`

| 順序 | 處理 | 錯誤 |
|---|---|---|
| 1 | 用 `SyncMetaEntity.query()` 讀取那一筆 | 查不到時 `CommonErrorCode.internal` |
| 2 | 確認已登入 | `SyncErrorCode.notSignedIn` |
| 3 | 用 `SyncMetaEntity.update()` 清除 `syncMetas.googleAccountEmail`、`syncMetas.lastSyncedAt`、`syncMetas.lastBackupID`，保留 `syncMetas.localModifiedAt`。影響筆數必須是 1 | 影響筆數不是 1 時 `CommonErrorCode.internal` |
| 4 | 呼叫 `AccountAuth.signOut()` | 失敗時忽略，不拋錯誤 |

先清除 `syncMetas`，是因為 App 是否登入以 `syncMetas.googleAccountEmail` 為準。這樣「App 有沒有登出」只取決於第 3 步的一次寫入。第 4 步失敗時，Google 那一邊留著登入狀態，但下次在 App 裡登入時，`AccountAuth.signIn()` 照樣會顯示帳號選擇，沒有實際的影響。

## 錯誤的轉換

`guardApiCall` 會把所有不是 `ApiException` 的例外轉成 `CommonErrorCode.internal`。所以 `SyncApi` 在私有方法裡先把介面的例外轉成 `ApiException`，`guardApiCall` 再原樣放行。

| 介面的例外 | 轉成 |
|---|---|
| `AccountAuthException` 的 `canceled` | `SyncErrorCode.signInCanceled` |
| `AccountAuthException` 的 `failed` | `CommonErrorCode.internal` |
| `BackupStorageException` 的 `network` | `SyncErrorCode.network` |
| `BackupStorageException` 的 `reauthRequired` | `SyncErrorCode.reauthRequired` |
| `BackupStorageException` 的 `failed` | `CommonErrorCode.internal` |
| `LocalDatabaseFileException` 的 `newerVersion` | `SyncErrorCode.newerVersion` |
| `LocalDatabaseFileException` 的 `failed` | `CommonErrorCode.internal` |

- 表格以外的錯誤（例如 entity 拋出的例外）一律是 `CommonErrorCode.internal`
- `SyncApi` 只在 `SyncApi.signIn()`、`SyncApi.signOut()` 直接呼叫 `AccountAuth`。`AccountAuthException` 的 `reauthRequired` 只會由 `AccountAuth.getDriveAccessToken()` 拋出，而它由 `GoogleDriveBackupStorage` 呼叫，已經轉成 `BackupStorageException`
- `LocalDatabaseFile` 的參數 `action`、`download` 拋出的 `BackupStorageException` 原樣拋出，所以上傳、下載的錯誤一樣照上表轉換
