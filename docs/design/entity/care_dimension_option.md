# CareDimensionOptionEntity

> 專案名稱：喵誌（MeowLog）
> 類別：`CareDimensionOptionEntity`（`entity/care_dimension_option_entity.dart`）
> 最後修訂：2026/10/25（M3-2）
> 說明：`careDimensionOptions` 表的 entity，給後端（api）使用。通則見「entity 與 api 規範」（docs/design/entity與api規範.md）。資料表見「資料結構初稿」（docs/design/資料結構初稿.md）的 `careDimensionOptions`。輸出的 model 欄位見「model 查表」（docs/design/models.md）。
> 使用的 api：`CareDimensionApi`（docs/design/api/care_dimension.md）

---

## 快速查表

| 方法 | 用途 |
|---|---|
| `query` | 讀取一個選項 |
| `watchQuery` | 監看一個選項 |
| `list` | 讀取選項的列表 |
| `watchList` | 監看選項的列表 |
| `create` | 新增一個選項 |
| `update` | 更新一個選項的欄位 |
| `delete` | 刪除一個選項 |

- entity 不檢查輸入，也不包裝錯誤。資料庫的例外原樣拋出，由 api 處理
- MVP 只用到讀取。`create`、`update`、`delete` 給 v1.1 的 F27 快捷選項管理使用（「產品定位與功能盤點」docs/design/產品定位與功能盤點.md）
- 修改或刪除選項不影響已記錄的資料，因為紀錄存的是選項文字的快照，不是外鍵

## 詳細說明

### `query`

#### 方法說明

讀取一個選項。

```dart
Future<CareDimensionOption?> query(int careDimOptID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `careDimOptID` | `int` | 要讀取的選項 |

#### 輸出參數

`Future<CareDimensionOption?>`，這個選項的 `CareDimensionOption`（model 欄位見 docs/design/models.md）。資料不存在時為 `null`。

### `watchQuery`

#### 方法說明

監看一個選項。`careDimensionOptions` 表有變動時，重新查詢並送出結果。

```dart
Stream<CareDimensionOption?> watchQuery(int careDimOptID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `careDimOptID` | `int` | 要監看的選項 |

#### 輸出參數

`Stream<CareDimensionOption?>`，每次送出這個選項目前的 `CareDimensionOption`（model 欄位見 docs/design/models.md）。資料不存在時送出 `null`。

### `list`

#### 方法說明

讀取選項的列表。

```dart
Future<List<CareDimensionOption>> list({int? careDimID, int? pageNo, int? pageSize})
```

- 排序：`sortOrder` 由小到大。`sortOrder` 相同時，`careDimOptID` 由小到大

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `careDimID` | `int?` | 選填。只列這個面向的選項。`null` 表示不篩選 |
| `pageNo` | `int?` | 選填。第幾頁，從 1 開始。`null` 表示第 1 頁。沒有 `pageSize` 時不使用 |
| `pageSize` | `int?` | 選填。一頁幾筆。`null` 表示不分頁，取全部 |

#### 輸出參數

`Future<List<CareDimensionOption>>`，符合條件的 `CareDimensionOption` 列表（model 欄位見 docs/design/models.md）。沒有符合的選項時為空列表。

### `watchList`

#### 方法說明

監看選項的列表。`careDimensionOptions` 表有變動時，重新查詢並送出結果。排序與條件和 `list` 相同。

```dart
Stream<List<CareDimensionOption>> watchList({int? careDimID})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `careDimID` | `int?` | 選填。同 `list` |

#### 輸出參數

`Stream<List<CareDimensionOption>>`，每次送出符合條件的 `CareDimensionOption` 列表（model 欄位見 docs/design/models.md）。沒有符合的選項時送出空列表。

### `create`

#### 方法說明

新增一個選項。

```dart
Future<int> create({required int careDimID, required String optText, required int sortOrder})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `careDimID` | `int` | 必填。所屬的面向 |
| `optText` | `String` | 必填。選項文字，照原樣寫入 |
| `sortOrder` | `int` | 必填。排序順序，照原樣寫入 |

#### 輸出參數

`Future<int>`，新增的選項的 `careDimOptID`。

### `update`

#### 方法說明

更新一個選項。沒給的欄位不更新。所屬的面向不能修改。

```dart
Future<int> update(int careDimOptID, {String? optText, int? sortOrder})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `careDimOptID` | `int` | 要更新的選項 |
| `optText` | `String?` | 選填。新的選項文字。`null` 表示不更新 |
| `sortOrder` | `int?` | 選填。新的排序順序。`null` 表示不更新 |

#### 輸出參數

`Future<int>`，影響的筆數。更新成功為 1。資料不存在，或沒有任何要更新的欄位時為 0。

### `delete`

#### 方法說明

刪除一個選項。

```dart
Future<int> delete(int careDimOptID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `careDimOptID` | `int` | 要刪除的選項 |

#### 輸出參數

`Future<int>`，影響的筆數。刪除成功為 1，資料不存在為 0。
