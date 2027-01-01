# FeedEntity

> 專案名稱：喵誌（MeowLog）
> 類別：`FeedEntity`（`entity/feed_entity.dart`）
> 最後修訂：2026/10/25（M3-2）
> 說明：`feeds` 表的 entity，給後端（api）使用。通則見「entity 與 api 規範」（docs/design/entity與api規範.md）。資料表見「資料結構初稿」（docs/design/資料結構初稿.md）的 `feeds`。輸出的 model 欄位見「model 查表」（docs/design/models.md）。
> 使用的 api：`FeedApi`（docs/design/api/feed.md）

---

## 快速查表

| 方法 | 用途 |
|---|---|
| `query` | 讀取一款飼料 |
| `watchQuery` | 監看一款飼料 |
| `list` | 讀取飼料的列表 |
| `watchList` | 監看飼料的列表 |
| `create` | 新增一款飼料 |
| `update` | 更新一款飼料的欄位 |
| `delete` | 刪除一款飼料；它的接受度由外鍵連鎖刪除 |

- entity 不檢查輸入，也不包裝錯誤。資料庫的例外原樣拋出，由 api 處理
- entity 不判斷飼料的分類（囤糧、正在食用、歷史）。分類由 api 以 `list`／`watchList` 的條件組合

## 詳細說明

### `query`

#### 方法說明

讀取一款飼料。

```dart
Future<Feed?> query(int feedID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedID` | `int` | 要讀取的飼料 |

#### 輸出參數

`Future<Feed?>`，這款飼料的 `Feed`（model 欄位見 docs/design/models.md）。資料不存在時為 `null`。

### `watchQuery`

#### 方法說明

監看一款飼料。`feeds` 表有變動時，重新查詢並送出結果。

```dart
Stream<Feed?> watchQuery(int feedID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedID` | `int` | 要監看的飼料 |

#### 輸出參數

`Stream<Feed?>`，每次送出這款飼料目前的 `Feed`（model 欄位見 docs/design/models.md）。資料不存在時送出 `null`。

### `list`

#### 方法說明

讀取飼料的列表。

```dart
Future<List<Feed>> list({bool? hasStartDate, bool? hasEndDate, DateTime? startDateTo, int? pageNo, int? pageSize})
```

- 排序：`startDate` 由新到舊，`startDate` 是 null 的排在最後。`startDate` 相同時，`feedID` 由大到小
- 條件之間是「而且」的關係

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `hasStartDate` | `bool?` | 選填。`true`：只列 `startDate` 不是 null 的飼料。`false`：只列 `startDate` 是 null 的飼料。`null` 表示不篩選 |
| `hasEndDate` | `bool?` | 選填。`true`：只列 `endDate` 不是 null 的飼料。`false`：只列 `endDate` 是 null 的飼料。`null` 表示不篩選 |
| `startDateTo` | `DateTime?` | 選填。只列 `startDate` 小於等於這個日期的飼料，只比較日期部分。`startDate` 是 null 的飼料不符合。`null` 表示不篩選 |
| `pageNo` | `int?` | 選填。第幾頁，從 1 開始。`null` 表示第 1 頁。沒有 `pageSize` 時不使用 |
| `pageSize` | `int?` | 選填。一頁幾筆。`null` 表示不分頁，取全部 |

#### 輸出參數

`Future<List<Feed>>`，符合條件的 `Feed` 列表（model 欄位見 docs/design/models.md）。沒有符合的飼料時為空列表。

### `watchList`

#### 方法說明

監看飼料的列表。`feeds` 表有變動時，重新查詢並送出結果。排序與條件和 `list` 相同。

```dart
Stream<List<Feed>> watchList({bool? hasStartDate, bool? hasEndDate, DateTime? startDateTo})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `hasStartDate` | `bool?` | 選填。同 `list` |
| `hasEndDate` | `bool?` | 選填。同 `list` |
| `startDateTo` | `DateTime?` | 選填。同 `list` |

#### 輸出參數

`Stream<List<Feed>>`，每次送出符合條件的 `Feed` 列表（model 欄位見 docs/design/models.md）。沒有符合的飼料時送出空列表。

### `create`

#### 方法說明

新增一款飼料。

```dart
Future<int> create({required String foodName, DateTime? startDate, DateTime? endDate, String? feedGranuleOptText, String? note})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `foodName` | `String` | 必填。品牌／品名，照原樣寫入 |
| `startDate` | `DateTime?` | 選填。開始吃的日期，只存日期部分。沒給時存 `null` |
| `endDate` | `DateTime?` | 選填。結束吃的日期，只存日期部分。沒給時存 `null` |
| `feedGranuleOptText` | `String?` | 選填。飼料顆粒大小的選項文字，照原樣寫入。沒給時存 `null` |
| `note` | `String?` | 選填。備註，照原樣寫入。沒給時存 `null` |

#### 輸出參數

`Future<int>`，新增的飼料的 `feedID`。

### `update`

#### 方法說明

更新一款飼料。沒給的欄位不更新。

```dart
Future<int> update(int feedID, {
  String? foodName,
  DateTime? startDate, bool clearStartDate = false,
  DateTime? endDate, bool clearEndDate = false,
  String? feedGranuleOptText, bool clearFeedGranuleOptText = false,
  String? note, bool clearNote = false,
})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedID` | `int` | 要更新的飼料 |
| `foodName` | `String?` | 選填。新的品牌／品名。`null` 表示不更新 |
| `startDate` | `DateTime?` | 選填。新的開始吃的日期。`null` 表示不更新 |
| `clearStartDate` | `bool` | 選填，預設 `false`。`true` 表示把 `startDate` 清成 `null`。和 `startDate` 同時給值時，以 `startDate` 為準 |
| `endDate` | `DateTime?` | 選填。新的結束吃的日期。`null` 表示不更新 |
| `clearEndDate` | `bool` | 選填，預設 `false`。`true` 表示把 `endDate` 清成 `null`。和 `endDate` 同時給值時，以 `endDate` 為準 |
| `feedGranuleOptText` | `String?` | 選填。新的飼料顆粒大小的選項文字。`null` 表示不更新 |
| `clearFeedGranuleOptText` | `bool` | 選填，預設 `false`。`true` 表示把 `feedGranuleOptText` 清成 `null`。和 `feedGranuleOptText` 同時給值時，以 `feedGranuleOptText` 為準 |
| `note` | `String?` | 選填。新的備註。`null` 表示不更新 |
| `clearNote` | `bool` | 選填，預設 `false`。`true` 表示把 `note` 清成 `null`。和 `note` 同時給值時，以 `note` 為準 |

#### 輸出參數

`Future<int>`，影響的筆數。更新成功為 1。資料不存在，或沒有任何要更新的欄位時為 0。

### `delete`

#### 方法說明

刪除一款飼料。依外鍵的 `ON DELETE CASCADE`，這款飼料在 `feedAcceptances` 的接受度會一併刪除。

```dart
Future<int> delete(int feedID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedID` | `int` | 要刪除的飼料 |

#### 輸出參數

`Future<int>`，影響的筆數（只計算 `feeds` 表）。刪除成功為 1，資料不存在為 0。
