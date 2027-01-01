# SyncMetaEntity

> 專案名稱：喵誌（MeowLog）
> 類別：`SyncMetaEntity`（`entity/sync_meta_entity.dart`）
> 最後修訂：2026/10/21（M2-5c）
> 說明：`syncMetas` 表的 entity，給後端（api）使用。通則見「entity 與 api 規範」（docs/design/entity與api規範.md）。資料表見「資料結構初稿」（docs/design/資料結構初稿.md）的 `syncMetas`。輸出的 model 欄位見「model 查表」（docs/design/models.md）。
> 使用的 api：`SyncApi`（docs/design/api/sync.md）

---

## 快速查表

| 方法 | 用途 |
|---|---|
| `query` | 讀取同步狀態 |
| `watchQuery` | 監看同步狀態 |
| `update` | 更新同步狀態的欄位 |

- 不提供 `list`、`watchList`、`create`、`delete`。因為 `syncMetas` 記錄的是整個資料庫的同步狀態，只會有一筆，由建立資料庫時自動寫入（「entity 與 api 規範」第 2 段的例外）
- 那一筆的 `syncMetaID` 固定是 1。entity 不寫死這個值，由 api 傳入
- entity 不檢查輸入，也不包裝錯誤。查不到資料時回傳 `null`，由 api 判斷。資料庫的例外原樣拋出，由 api 處理
- 寫入的時間照原樣存入，轉成 UTC 是 api 的責任

## 詳細說明

### `query`

#### 方法說明

讀取同步狀態。

```dart
Future<SyncMeta?> query(int syncMetaID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `syncMetaID` | `int` | 要讀取的那一筆，固定是 1 |

#### 輸出參數

`Future<SyncMeta?>`，那一筆的 `SyncMeta`（model 欄位見 docs/design/models.md）。資料不存在時為 `null`。

### `watchQuery`

#### 方法說明

監看同步狀態。`syncMetas` 表有變動時，重新查詢並送出結果。

```dart
Stream<SyncMeta?> watchQuery(int syncMetaID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `syncMetaID` | `int` | 要監看的那一筆，固定是 1 |

#### 輸出參數

`Stream<SyncMeta?>`，每次送出那一筆目前的 `SyncMeta`（model 欄位見 docs/design/models.md）。資料不存在時送出 `null`。

#### 限制

trigger 更新 `localModifiedAt` 時，drift 不知道 `syncMetas` 被改了，所以不會送出新的結果。只有透過 drift 寫入 `syncMetas`（例如 `update`）時才會送出。帳號與同步畫面只需要即時顯示 `lastSyncedAt`，它由 `update` 寫入，所以不受影響。

### `update`

#### 方法說明

更新同步狀態。沒給的欄位不更新。

```dart
Future<int> update(int syncMetaID, {
  String? googleAccountEmail, bool clearGoogleAccountEmail = false,
  DateTime? lastSyncedAt, bool clearLastSyncedAt = false,
  DateTime? localModifiedAt, bool clearLocalModifiedAt = false,
  String? lastBackupID, bool clearLastBackupID = false
})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `syncMetaID` | `int` | 要更新的那一筆，固定是 1 |
| `googleAccountEmail` | `String?` | 選填。目前登入的帳號。`null` 表示不更新 |
| `clearGoogleAccountEmail` | `bool` | 選填，預設 `false`。`true` 表示把 `googleAccountEmail` 清成 `null`。和 `googleAccountEmail` 同時給值時，以 `googleAccountEmail` 為準 |
| `lastSyncedAt` | `DateTime?` | 選填。最後同步時間。`null` 表示不更新 |
| `clearLastSyncedAt` | `bool` | 選填，預設 `false`。`true` 表示把 `lastSyncedAt` 清成 `null`。和 `lastSyncedAt` 同時給值時，以 `lastSyncedAt` 為準 |
| `localModifiedAt` | `DateTime?` | 選填。本機最後修改時間，平常由 trigger 更新，只有還原時由 api 改寫。`null` 表示不更新 |
| `clearLocalModifiedAt` | `bool` | 選填，預設 `false`。`true` 表示把 `localModifiedAt` 清成 `null`。和 `localModifiedAt` 同時給值時，以 `localModifiedAt` 為準 |
| `lastBackupID` | `String?` | 選填。上次上傳或還原的備份編號。`null` 表示不更新 |
| `clearLastBackupID` | `bool` | 選填，預設 `false`。`true` 表示把 `lastBackupID` 清成 `null`。和 `lastBackupID` 同時給值時，以 `lastBackupID` 為準 |

#### 輸出參數

`Future<int>`，影響的筆數。更新成功為 1。資料不存在，或沒有任何要更新的欄位時為 0。

#### 各情境的用法

上傳指本機 → 雲端，還原指雲端 → 本機。

| 情境 | 由誰呼叫 | 給的參數 |
|---|---|---|
| 登入成功 | `SyncApi.signIn()` | `googleAccountEmail` |
| 上傳成功 | `SyncApi.upload()` | `lastSyncedAt`（與上傳的 `BackupProperties.uploadedAt` 相同）、`lastBackupID`（這次上傳產生的 `backupID`）。`localModifiedAt` 不變 |
| 本機與雲端都沒有變動（不傳輸） | `SyncApi.markSynced()` | `lastSyncedAt` |
| 還原：在暫存檔上改寫 | `SqliteLocalDatabaseFile`（`restore` 的第 3 步） | 4 個欄位都給值。`googleAccountEmail` 是目前的帳號，`lastSyncedAt` 是還原的時間，`lastBackupID` 是這份備份的 `backupID`，`localModifiedAt` 與 `lastSyncedAt` 相同。暫存檔用另一個 `AppDatabase` 開啟，再建立一個 `SyncMetaEntity` 操作它 |
| 登出 | `SyncApi.signOut()` | `clearGoogleAccountEmail`、`clearLastSyncedAt`、`clearLastBackupID`。`localModifiedAt` 保留 |
