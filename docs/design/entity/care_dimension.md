# CareDimensionEntity

> 專案名稱：喵誌（MeowLog）
> 類別：`CareDimensionEntity`（`entity/care_dimension_entity.dart`）
> 最後修訂：2026/10/25（M3-2）
> 說明：`careDimensions` 表的 entity，給後端（api）使用。通則見「entity 與 api 規範」（docs/design/entity與api規範.md）。資料表見「資料結構初稿」（docs/design/資料結構初稿.md）的 `careDimensions`。輸出的 model 欄位見「model 查表」（docs/design/models.md）。
> 使用的 api：`CareDimensionApi`（docs/design/api/care_dimension.md）

---

## 快速查表

| 方法 | 用途 |
|---|---|
| `query` | 讀取一個面向 |
| `watchQuery` | 監看一個面向 |
| `list` | 讀取面向的列表 |
| `watchList` | 監看面向的列表 |

- 不提供 `create`、`update`、`delete`。因為面向是 App 內建的 6 筆，由建立資料庫時寫入，使用者不能新增或刪除（「entity 與 api 規範」第 2 段的例外）
- entity 不檢查輸入，也不包裝錯誤。資料庫的例外原樣拋出，由 api 處理
- 同一組 `category`、`code` 最多只有一筆（資料表的 unique 限制）。要找特定的面向時，以 `list` 同時給 `category` 與 `code`，結果是 0 筆或 1 筆

## 詳細說明

### `query`

#### 方法說明

讀取一個面向。

```dart
Future<CareDimension?> query(int careDimID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `careDimID` | `int` | 要讀取的面向 |

#### 輸出參數

`Future<CareDimension?>`，這個面向的 `CareDimension`（model 欄位見 docs/design/models.md）。資料不存在時為 `null`。

### `watchQuery`

#### 方法說明

監看一個面向。`careDimensions` 表有變動時，重新查詢並送出結果。

```dart
Stream<CareDimension?> watchQuery(int careDimID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `careDimID` | `int` | 要監看的面向 |

#### 輸出參數

`Stream<CareDimension?>`，每次送出這個面向目前的 `CareDimension`（model 欄位見 docs/design/models.md）。資料不存在時送出 `null`。

### `list`

#### 方法說明

讀取面向的列表，依 `careDimID` 由小到大排序。條件之間是「而且」的關係。

```dart
Future<List<CareDimension>> list({CareCategory? category, String? code, int? pageNo, int? pageSize})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `category` | `CareCategory?` | 選填。只列這個照護類別的面向。`null` 表示不篩選 |
| `code` | `String?` | 選填。只列這個內部代碼的面向。`null` 表示不篩選 |
| `pageNo` | `int?` | 選填。第幾頁，從 1 開始。`null` 表示第 1 頁。沒有 `pageSize` 時不使用 |
| `pageSize` | `int?` | 選填。一頁幾筆。`null` 表示不分頁，取全部 |

#### 輸出參數

`Future<List<CareDimension>>`，符合條件的 `CareDimension` 列表（model 欄位見 docs/design/models.md）。沒有符合的面向時為空列表。

### `watchList`

#### 方法說明

監看面向的列表。`careDimensions` 表有變動時，重新查詢並送出結果。排序與條件和 `list` 相同。

```dart
Stream<List<CareDimension>> watchList({CareCategory? category, String? code})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `category` | `CareCategory?` | 選填。同 `list` |
| `code` | `String?` | 選填。同 `list` |

#### 輸出參數

`Stream<List<CareDimension>>`，每次送出符合條件的 `CareDimension` 列表（model 欄位見 docs/design/models.md）。沒有符合的面向時送出空列表。
