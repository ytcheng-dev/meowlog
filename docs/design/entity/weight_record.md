# WeightRecordEntity

> 專案名稱：喵誌（MeowLog）
> 類別：`WeightRecordEntity`（`entity/weight_record_entity.dart`）
> 最後修訂：2026/12/23（M4-3b）
> 說明：`weightRecords` 表的 entity，給後端（api）使用。通則見「entity 與 api 規範」（docs/design/entity與api規範.md）；資料表見「資料結構初稿」（docs/design/資料結構初稿.md）的 `weightRecords`；輸出的 model 欄位見「model 查表」（docs/design/models.md）。
> 使用的 api：`WeightRecordApi`（docs/design/api/weight_record.md）

---

## 快速查表

| 方法 | 用途 |
|---|---|
| `query` | 讀取一筆體重紀錄 |
| `watchQuery` | 監看一筆體重紀錄 |
| `list` | 讀取體重紀錄的列表 |
| `watchList` | 監看體重紀錄的列表 |
| `create` | 新增一筆體重紀錄 |
| `update` | 更新一筆體重紀錄的欄位 |
| `delete` | 刪除一筆體重紀錄 |

entity 不檢查輸入，也不包裝錯誤；資料庫的例外原樣拋出，由 api 處理。

## 詳細說明

### `query`

#### 方法說明

讀取一筆體重紀錄。

```dart
Future<WeightRecord?> query(int wgtRecID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `wgtRecID` | `int` | 要讀取的體重紀錄 |

#### 輸出參數

`Future<WeightRecord?>`，這筆體重紀錄的 `WeightRecord`（model 欄位見 docs/design/models.md）；資料不存在時為 `null`。

### `watchQuery`

#### 方法說明

監看一筆體重紀錄；`weightRecords` 表有變動時，重新查詢並送出結果。

```dart
Stream<WeightRecord?> watchQuery(int wgtRecID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `wgtRecID` | `int` | 要監看的體重紀錄 |

#### 輸出參數

`Stream<WeightRecord?>`，每次送出這筆體重紀錄目前的 `WeightRecord`（model 欄位見 docs/design/models.md）；資料不存在時送出 `null`。

### `list`

#### 方法說明

讀取體重紀錄的列表，依 `eventDate` 由新到舊排序；`eventDate` 相同時，依 `wgtRecID` 由大到小排序。

```dart
Future<List<WeightRecord>> list({int? catID, DateTime? eventDateFrom, DateTime? eventDateTo, int? pageNo, int? pageSize})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `catID` | `int?` | 選填。只列這隻貓的體重紀錄；`null` 表示不篩選 |
| `eventDateFrom` | `DateTime?` | 選填。只列 `eventDate` 大於等於這一天的體重紀錄，包含這一天；`null` 表示沒有下限 |
| `eventDateTo` | `DateTime?` | 選填。只列 `eventDate` 小於等於這一天的體重紀錄，包含這一天；`null` 表示沒有上限 |
| `pageNo` | `int?` | 選填。第幾頁，從 1 開始；`null` 表示第 1 頁；沒有 `pageSize` 時不使用 |
| `pageSize` | `int?` | 選填。一頁幾筆；`null` 表示不分頁，取全部 |

#### 輸出參數

`Future<List<WeightRecord>>`，符合條件的 `WeightRecord` 列表（model 欄位見 docs/design/models.md）；沒有符合的體重紀錄時為空列表。

### `watchList`

#### 方法說明

監看體重紀錄的列表，排序與 `list` 相同；`weightRecords` 表有變動時，重新查詢並送出結果。

```dart
Stream<List<WeightRecord>> watchList({int? catID, DateTime? eventDateFrom, DateTime? eventDateTo})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `catID` | `int?` | 選填。只列這隻貓的體重紀錄；`null` 表示不篩選 |
| `eventDateFrom` | `DateTime?` | 選填。只列 `eventDate` 大於等於這一天的體重紀錄，包含這一天；`null` 表示沒有下限 |
| `eventDateTo` | `DateTime?` | 選填。只列 `eventDate` 小於等於這一天的體重紀錄，包含這一天；`null` 表示沒有上限 |

#### 輸出參數

`Stream<List<WeightRecord>>`，每次送出符合條件的 `WeightRecord` 列表（model 欄位見 docs/design/models.md）；沒有符合的體重紀錄時送出空列表。

### `create`

#### 方法說明

新增一筆體重紀錄。

```dart
Future<int> create({required int catID, required DateTime eventDate, required int weightInGrams, String? note})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `catID` | `int` | 必填。這筆體重紀錄屬於哪隻貓 |
| `eventDate` | `DateTime` | 必填。事件發生日期，只使用年月日 |
| `weightInGrams` | `int` | 必填。體重，單位是公克 |
| `note` | `String?` | 選填。備註，照原樣寫入；沒給時存 `null` |

#### 輸出參數

`Future<int>`，新增的體重紀錄的 `wgtRecID`。

### `update`

#### 方法說明

更新一筆體重紀錄；沒給的欄位不更新。不能更新 `catID`。

```dart
Future<int> update(int wgtRecID, {DateTime? eventDate, int? weightInGrams, String? note, bool clearNote = false})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `wgtRecID` | `int` | 要更新的體重紀錄 |
| `eventDate` | `DateTime?` | 選填。新的事件發生日期；`null` 表示不更新 |
| `weightInGrams` | `int?` | 選填。新的體重，單位是公克；`null` 表示不更新 |
| `note` | `String?` | 選填。新的備註；`null` 表示不更新 |
| `clearNote` | `bool` | 選填，預設 `false`。`true` 表示把 `note` 清成 `null`；和 `note` 同時給值時，以 `note` 為準 |

#### 輸出參數

`Future<int>`，影響的筆數：更新成功為 1；資料不存在，或沒有任何要更新的欄位時為 0。

### `delete`

#### 方法說明

刪除一筆體重紀錄。

```dart
Future<int> delete(int wgtRecID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `wgtRecID` | `int` | 要刪除的體重紀錄 |

#### 輸出參數

`Future<int>`，影響的筆數：刪除成功為 1，資料不存在為 0。
