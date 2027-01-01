# DatabaseInfoEntity

> 專案名稱：喵誌（MeowLog）
> 類別：`DatabaseInfoEntity`（`entity/database_info_entity.dart`）
> 最後修訂：2026/10/21（M2-5c）
> 說明：提供本機資料庫本身的資訊，給後端（api）使用。它沒有對應的資料表，是「entity 與 api 規範」（docs/design/entity與api規範.md）第 2 段的例外。
> 使用的 api：`SyncApi`（docs/design/api/sync.md）

---

## 快速查表

| 方法 | 用途 |
|---|---|
| `schemaVersion` | 取得 App 的 drift schema 版本 |

- 不提供 entity 的 7 個基本方法，因為它沒有對應的資料表
- 存在的理由是 api 不直接操作 `AppDatabase`（「開發規範」第 3 段）。api 需要的資料庫本身的資訊，都經過這個 entity 取得
- 以後如果還需要其他資料庫層級的資訊（例如檔案大小），加在這個 entity

## 詳細說明

### `schemaVersion`

#### 方法說明

取得 App 的 drift schema 版本，也就是 `AppDatabase.schemaVersion`。

```dart
int get schemaVersion
```

- 是 getter，不是 `Future`。因為它是程式碼裡的常數，不用查詢資料庫
- 不讀取資料庫檔案的 `user_version`。暫存檔的 `user_version` 由 `SqliteLocalDatabaseFile` 自己檢查

#### 輸入參數

無。

#### 輸出參數

`int`，App 的 schema 版本，目前是 1。
