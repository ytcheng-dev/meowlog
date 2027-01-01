# M2-5a trigger 實作參考

> 用途：實作 `AppDatabase` 的 `beforeOpen` 時查閱用，整理 M2-5a 對話中定案的內容與會用到的 API。不是規格文件，定案的內容會在 M2-5a 收尾時寫進「技術選型與架構」「資料結構初稿」等設計文件。
> 內容以 M2-5a 實作前的討論為準，之後不另外更新。
> 整理日期：2026/10/19（M2-5a）

---

## 1. 目標與範圍

只修改 `lib/db/app_database.dart`，在 `beforeOpen` 加上兩件事：

| 項目 | 內容 |
|---|---|
| `_initSyncMeta` | 建立資料庫時，寫入 `syncMetas` 唯一的一筆，欄位全是 null |
| 重建 trigger | 每次開啟資料庫時，刪掉所有本機變動的 trigger，再為 `syncMetas` 以外的每張表重新建立 |

**不在這份文件的範圍**
- trigger 的測試（`test/db/app_database_test.dart`）：由 Claude Code 撰寫
- `SyncMetaEntity` 與它的測試
- `sync_metas_test.dart` 的調整：加上 `_initSyncMeta` 之後，這個測試檔裡「先 `insert` 一筆」的測試會因為主鍵重複而失敗，這是預期中的結果，處理方式另外決定

## 2. 已定案的內容

**`beforeOpen` 的順序**
1. `PRAGMA foreign_keys = ON`（原本就有）
2. `details.wasCreated` 為 true 時：
   - 寫入面向與選項的預設資料（原本就有）
   - `_initSyncMeta`
3. 重建 trigger（每次開啟都執行）

這樣排的原因：
- 新建資料庫時，寫入預設資料的時候 trigger 還不存在，所以預設資料不會更新 `localModifiedAt`。新安裝的 App，`localModifiedAt` 是 null
- 還原（雲端 → 本機）後重新開啟時，`wasCreated` 是 false，不會寫入預設資料。重建 trigger 本身不會觸發 trigger，所以還原時寫好的 `localModifiedAt` 不會被改掉

**`_initSyncMeta`**
- 寫成頂層私有函式，跟 `_initCareDimensionSeed` 的寫法相同
- 寫入一筆，`syncMetaID` 用預設值 1，其他欄位不給值

**重建 trigger**
- 整批包在一個交易裡，中途失敗時整批回滾，維持原本的 trigger
- 先刪除：查 `sqlite_schema`，刪掉所有名稱符合 `localModified_*` 的 trigger
- 再建立：走過 `allTables`，排除 `syncMetas`，每張表建立 `insert`、`update`、`delete` 三個 trigger
- 不用 `IF NOT EXISTS`，因為每次都先刪掉了

**命名**
- 格式：`localModified_<表名>_<事件>`
- 表名用 SQL 裡的名稱（駝峰，例如 `feedChanges`）
- 事件用小寫：`insert`、`update`、`delete`
- 例如 `localModified_cats_insert`、`localModified_feedChanges_update`

**trigger 寫入的時間**
- `strftime('%Y-%m-%dT%H:%M:%fZ', 'now')`
- 結果例如 `2026-01-05T10:30:00.123Z`，跟 drift 存 UTC `DateTime` 的格式相同，drift 讀回來是 UTC 的 `DateTime`

## 3. trigger 的 SQL

以 `cats` 的新增為例：

```sql
CREATE TRIGGER localModified_cats_insert
AFTER INSERT ON cats
BEGIN
  UPDATE syncMetas SET localModifiedAt = strftime('%Y-%m-%dT%H:%M:%fZ', 'now') WHERE syncMetaID = 1;
END
```

- 會隨著表與事件改變的只有三個地方：trigger 名稱、`AFTER INSERT` 的事件、`ON cats` 的表名
- `BEGIN` 與 `END` 之間的內容，每個 trigger 都一樣
- 刪除：

```sql
DROP TRIGGER localModified_cats_insert
```

## 4. 會用到的 API

**drift（在 `AppDatabase` 裡，`this` 就是資料庫）**

| API | 作用 | 回傳 |
|---|---|---|
| `allTables` | `@DriftDatabase(tables: [...])` 裡列出的所有表 | `Iterable<TableInfo>` |
| `table.actualTableName` | 表在 SQL 裡的名稱，例如 `feedChanges` | `String` |
| `syncMetas` | `syncMetas` 表本身，可以拿來跟 `allTables` 裡的表比較 | `$SyncMetasTable` |
| `customStatement(sql)` | 執行一段沒有回傳結果的 SQL，例如 `CREATE TRIGGER`、`DROP TRIGGER` | `Future<void>` |
| `customSelect(sql).get()` | 執行查詢，取得所有結果 | `Future<List<QueryRow>>` |
| `row.read<String>('name')` | 從查詢結果的一列讀出欄位 | `String` |
| `transaction(() async { ... })` | 把裡面的操作包成一個交易，拋出例外時整批回滾 | `Future<T>` |

- 「entity 與 api 規範」的「不使用 `customStatement` 寫入資料」指的是寫入資料列。建立與刪除 trigger 是變更資料庫結構，用 `customStatement`
- trigger 的 SQL 裡有單引號（`'now'`），Dart 的字串可以改用雙引號，或用 `'''...'''` 包住多行

**SQLite**

| 項目 | 說明 |
|---|---|
| `sqlite_schema` | SQLite 內建的表，每個表、索引、trigger 各一列。只能讀，不能直接寫。`CREATE`、`DROP` 時 SQLite 自動維護 |
| `type` 欄位 | `'table'`、`'trigger'` 等 |
| `name` 欄位 | 名稱 |
| `tbl_name` 欄位 | trigger 掛在哪張表 |
| `GLOB` | 比對名稱。`*` 代表任意長度的任意字元，`_` 就是底線本身，區分大小寫 |

查詢這組 trigger 的名稱：

```sql
SELECT name FROM sqlite_schema WHERE type = 'trigger' AND name GLOB 'localModified_*'
```

## 5. 實作時可以想一想

- 排除 `syncMetas` 的時候，要拿什麼來比較？用表物件比較，跟用名稱字串比較，各有什麼好處？
- 一張表的三個事件，SQL 只差在事件那個字和名稱的結尾。怎麼寫才不用複製三次？
- 重建 trigger 的函式要放在哪裡、取什麼名字？可以參考 `_initCareDimensionSeed`
- 交易裡如果建立某一個 trigger 失敗，資料庫裡會剩下什麼？

## 6. 寫完後怎麼確認

trigger 的測試（`test/db/app_database_test.dart`）之後由 Claude Code 撰寫。寫完後可以先跑現有的測試，確認沒有影響其他表：

```
flutter test
```

- `sync_metas_test.dart` 會有測試失敗，原因見第 1 段
- 其他測試檔應該全部通過。如果有其他表的測試失敗，可能是 trigger 的 SQL 寫錯，例如表名或欄位名拼錯
