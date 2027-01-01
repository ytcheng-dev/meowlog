# LocalDatabaseFile

> 專案名稱：喵誌（MeowLog）
> 介面：`LocalDatabaseFile`（`interfaces/local_database_file.dart`）
> 實作：`SqliteLocalDatabaseFile`（`db/sqlite_local_database_file.dart`）
> 最後修訂：2026/10/21（M2-5c）
> 說明：本機資料庫檔案的快照與還原（M2-5b）。共通的說明見「介面」（docs/design/interfaces/README.md）。為什麼用快照、還原的順序等機制，見「技術選型與架構」（docs/design/技術選型與架構.md）的「同步的實作機制」。
> 使用的 api：`SyncApi`（docs/design/api/sync.md）

---

## 介面（`LocalDatabaseFile`）

- 介面放在 `interfaces/local_database_file.dart`，實作是 `db/sqlite_local_database_file.dart` 的 `SqliteLocalDatabaseFile`，由 `localDatabaseFileProvider` 建立
- 它不是外部服務。抽象成介面，是為了讓同步 api 的測試可以注入假的實作，只驗證什麼情況呼叫快照或還原
- 同步 api 只認得介面，不直接操作資料庫檔案
- 方法與錯誤：

| 方法 | 作用 | 失敗時的錯誤碼 |
|---|---|---|
| `withSnapshot(action)` | 產生快照，交給 `action` 使用（例如上傳）。結束後不論成功或失敗都刪除快照，回傳 `action` 的回傳值 | `failed`。`action` 拋出的錯誤原樣拋出 |
| `restore(download:, googleAccountEmail:, backupID:, restoredAt:)` | 呼叫 `download` 把雲端備份下載到暫存檔，再確認、改寫 `syncMetas`、取代、重新開啟 | `newerVersion`（暫存檔的 `user_version` 比 App 新）、`failed`。`download` 拋出的錯誤原樣拋出 |

- 下載由傳入的函式負責，因為呼叫 `BackupStorage` 是同步 api 的事。暫存檔的建立、檢查與刪除都在 `restore` 裡，不分散在呼叫的一方
- 錯誤以 `LocalDatabaseFileException` 拋出，由同步 api 轉成 api 的錯誤碼（見「同步的 api」docs/design/api/sync.md 的「錯誤的轉換」）

## 檔案的位置（`db/database_paths.dart`）

| 函式 | 路徑 | 說明 |
|---|---|---|
| `localDatabasePath()` | Documents 資料夾加上 `meowlog.sqlite` | 本機資料庫。開啟本機資料庫時透過 `DriftNativeOptions` 的 `databasePath` 傳入，還原也用同一個函式。已有使用者後不能更改檔名，否則 App 會找不到舊的資料 |
| `restoreTempPath()` | Documents 資料夾加上 `meowlog_restore.sqlite` | 暫存檔。必須和本機資料庫在同一個資料夾，取代用的 `rename` 才是原子操作 |
| `snapshotPath()` | cache 資料夾加上 `meowlog_snapshot.sqlite` | 快照。上傳完就刪除，所以放在系統可以清理、Android 自動備份也不會備份的地方 |
| `localDatabaseSidecarPaths()` | 本機資料庫的路徑分別加上 `-journal`、`-wal`、`-shm` | 附屬檔案。名稱是 SQLite 的命名規則 |

- App 會碰到的檔案路徑都集中在這個檔案，其他程式不自己組路徑
- 路徑函式都從 `SqliteLocalDatabaseFile` 的建構子傳入，因為它們用到 `path_provider`，單元測試無法呼叫

## 快照
- 產生前先刪除上一次留下的快照，因為 `VACUUM INTO` 的目的地必須不存在
- 在本機資料庫上執行 `VACUUM INTO ?`，路徑用參數傳入。`VACUUM INTO` 不能在交易裡執行
- 快照裡的 `syncMetas` 是上傳那台裝置的值，還原時才改寫

## 還原的步驟

```
0. 取得本機資料庫與暫存檔的路徑
1. 刪除上一次留下的暫存檔
2. 呼叫 download，把雲端備份下載到暫存檔
3. 確認暫存檔可以使用、改寫 syncMetas，然後關閉暫存檔
4. 關閉本機資料庫的連線
5. 檢查本機資料庫旁邊有沒有 journal 檔、-wal、-shm
   ├─ 都沒有：6. 取代（rename 暫存檔 → 本機資料庫）　7. 重新開啟本機資料庫
   └─ 有任何一個：不取代，刪除暫存檔，重新開啟本機資料庫，拋 failed
```

- 第 6 步是唯一的切換點。之前失敗或被中斷時，本機資料庫維持原狀。之後被中斷時，取代後的本機資料庫已經完整

## 確認暫存檔可以使用（第 3 步）
- 開啟之前，讀取暫存檔的前 100 個位元組（SQLite 的檔案標頭）：
  - 不到 100 個位元組，或開頭不是 `SQLite format 3\0`：`failed`
  - 第 60～63 個位元組的 `user_version` 是 0：`failed`。因為 drift 建立的資料庫一定會寫入 schema 版本
  - `user_version` 比 App 的 `schemaVersion` 新：`newerVersion`
- 標頭一定要在開啟之前檢查
  - 空檔案交給 drift 開啟時，會被當成新的資料庫，寫入預設資料與 `syncMetas` 那一筆，之後的檢查都會通過
  - 結果是用空的資料庫取代本機資料庫，使用者的資料全部消失。破壞驗證時確認過這個情況
- App 的 `schemaVersion` 用 `currentDatabase().schemaVersion` 讀取
- 開啟之後（用另一個 `AppDatabase` 開啟暫存檔）：
  - `PRAGMA integrity_check` 必須只回傳一列 `ok`。這是第一次查詢，`beforeOpen` 會在這時執行。版本比 App 舊時，drift 的 migration 也在這時執行
  - 用 `SyncMetaEntity` 改寫 `syncMetas` 的 4 個欄位，影響筆數必須是 1。舊的表結構（例如沒有 `localModifiedAt`）會在這一步出錯
- 不用 `PRAGMA application_id` 標記喵誌的資料庫，因為以上的檢查已經涵蓋實際會遇到的情況

## 取代（第 4～6 步）
- 第 4 步只關閉連線（`db.executor.close()`），不呼叫 `db.close()`
  - `db.close()` 會先等每個監看中的查詢的監聽者收到結束事件，才關閉連線
  - Riverpod 3 會暫停畫面上看不到的 `StreamProvider`，被暫停的監聽者收不到事件，`close()` 就會一直等
  - 實機確認時，在測試畫面還原，下面的貓咪總覽被暫停，還原就卡在這一步。單元測試沒有 Riverpod，所以沒有抓到，之後補上了「有被暫停的監聽者時仍然能完成還原」的測試
  - 監看中的查詢由第 7 步的作廢處理。Riverpod 重建被暫停的 `StreamProvider` 時，會取消舊的訂閱。在那之前，舊的 `AppDatabase` 物件會暫時留在記憶體，但連線與檔案都已經關閉
- 第 5 步發現附屬檔案時不刪除，交給 SQLite 在重新開啟時回滾
  - 取代時如果旁邊留著舊資料庫的 hot journal，重新開啟時 SQLite 只看檔名，會把它套用到取代後的本機資料庫上，造成損壞
  - 自己刪除 hot journal 的話，本機資料庫就無法回滾，可能停在交易做到一半的狀態
- 喵誌沒有使用 WAL，`-wal`、`-shm` 實際上不會出現。一起檢查是為了以後改用 WAL 時的保護

## 錯誤與清理

| 發生的情況 | 刪除暫存檔 | 重新開啟本機資料庫 | 拋出 |
|---|---|---|---|
| 第 1 步刪除失敗 | — | 不用 | `failed` |
| 第 2 步 `download` 拋錯 | 要 | 不用 | 原樣拋出 |
| 第 3 步標頭或 `user_version` 不對 | 要 | 不用 | `failed` 或 `newerVersion` |
| 第 3 步開啟後的確認失敗 | 要 | 不用 | `failed` |
| 第 4 步關閉失敗 | 要 | 要 | `failed` |
| 第 5 步找到附屬檔案 | 要 | 要 | `failed` |
| 第 6 步取代失敗 | 要 | 要 | `failed` |
| 第 7 步重新開啟失敗 | — | — | `failed` |

- 刪除暫存檔失敗時忽略，因為下一次還原會先刪除
- 失敗分支的重新開啟也失敗時，忽略這個錯誤，拋出原本的錯誤。`appDatabaseProvider` 已經作廢，下次讀取時會再嘗試開啟
- 第 7 步失敗時已經取代，無法回到取代前的狀態，只拋 `failed`

## 和 `appDatabaseProvider` 的配合
- `localDatabaseFileProvider` 建立實作時傳入兩個函式：
  - `currentDatabase`：`ref.read(appDatabaseProvider)`。每次呼叫都取得目前的本機資料庫，因為還原後實例會換掉
  - `reopenDatabase`：作廢 `appDatabaseProvider`，馬上讀取新的實例並執行 `SELECT 1`，等待本機資料庫真的開啟完成。只作廢的話，要等之後第一次查詢才會開啟
- `localDatabaseFileProvider` 不 `ref.watch(appDatabaseProvider)`，否則作廢本機資料庫時，它自己也會被作廢重建，而還原正在它身上執行
- 依賴本機資料庫的 entity、api、畫面的 `StreamProvider`，靠作廢連帶更新
- 同步 api 呼叫 `restore` 之後，同一次呼叫裡不能再用它手上的 entity，因為那是舊的本機資料庫

## 測試與實機確認
- `SqliteLocalDatabaseFile` 的單元測試用暫存資料夾裡真的檔案，共 18 個
- `app_database_test.dart` 確認 drift 重複關閉不會拋錯，因為作廢 `appDatabaseProvider` 時，`onDispose` 會再關閉一次
- 破壞驗證：拿掉標頭檢查、改寫 `syncMetas` 少一個欄位、失敗時沒有刪除暫存檔，都會變紅
- 實機用暫時的測試畫面確認了路徑沒變、`journal_mode` 是 `delete`、快照與還原的結果、還原後畫面自動更新，確認完已移除
