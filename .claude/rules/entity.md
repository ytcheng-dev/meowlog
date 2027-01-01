---
paths:
  - "app/lib/entity/**/*.dart"
---

# entity 寫法

開始前先讀 `docs/design/entity與api規範.md` 第 1、2 段，以及該資料表的 entity 文件 `docs/design/entity/<資料表>.md`。
`app/lib/entity/trans/` 底下的 trans 不適用本文件，改依「docs/design/entity與api規範.md」第 2 段的「trans」，以及 trans 文件 `docs/design/entity/trans/<功能>.md`。

## 檔案與類別
- 每張獨立資料表一個 entity（純關聯表不需要）：`app/lib/entity/<資料表單數的 snake_case>_entity.dart`，類別 `XxxEntity`（例如 `cat_entity.dart`、`CatEntity`）
- 建構子接收 `AppDatabase`：`XxxEntity(this._db)`；不依賴 Riverpod
- entity 共用的輔助程式放 `app/lib/entity/util/`

## 基本方法：一律提供以下 7 個
| 方法 | 參數 | 回傳 |
|---|---|---|
| `query` | 識別碼 | `Future<Model?>` |
| `watchQuery` | 識別碼 | `Stream<Model?>` |
| `list` | 條件、`pageNo`、`pageSize` | `Future<List<Model>>` |
| `watchList` | 條件 | `Stream<List<Model>>` |
| `create` | 欄位 | `Future<int>`（新資料的識別碼） |
| `update` | 識別碼、欄位 | `Future<int>`（影響筆數） |
| `delete` | 識別碼 | `Future<int>`（影響筆數） |

- 例外：有些 entity 不提供部分基本方法（例如 `CareDimensionEntity`），以「entity 與 api 規範」第 2 段的例外與該 entity 的文件為準

## `create`
- 自動遞增的主鍵以外，每個欄位都是參數
- 不可為 null 且沒有預設值：`required`；可為 null：選填，沒傳存 `null`；有預設值：選填，沒傳用資料庫預設值

## `update`
- 欄位參數為 `null` 表示不更新
- 可為 null 的欄位另有 `clearXxx` 旗標（`true` 表示清成 `null`）；不可為 null 的欄位沒有 `clearXxx`
- `xxx` 和 `clearXxx` 同時給值時以 `xxx` 為準，entity 不另外檢查、不拋錯

## `list`／`watchList` 的條件
- 都是具名選填參數，`null` 表示不使用
- 等於：參數名稱與欄位名稱相同；區間：`<欄位>From`、`<欄位>To`，兩端都包含
- `list` 一律帶 `pageNo`、`pageSize`，換算一律用 `entity/util/pagination.dart` 的 `toLimitOffset`；`watchList` 不分頁
- 排序固定寫在 entity 裡

## 寫入
- 一律用 drift 的 API（`into(...).insert`、`update(...)`、`delete(...)`），drift 才能通知監看的查詢
- 需要原生 SQL 時用 `customUpdate` 並以 `updates` 宣告改動的表；不用 `customStatement` 寫入資料
- `XxxCompanion` 只在 entity 內部使用；對外的方法只用一般參數與 model

## 不做的事
- 不檢查輸入、不拋 `ApiException`：輸入檢查與錯誤碼都是 api 的工作
- 不 import `api/`、`providers/`、`screens/`