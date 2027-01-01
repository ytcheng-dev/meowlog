# FeedAcceptanceEntity

> 專案名稱：喵誌（MeowLog）
> 類別：`FeedAcceptanceEntity`（`entity/feed_acceptance_entity.dart`）
> 最後修訂：2026/10/25（M3-2）
> 說明：`feedAcceptances` 表的 entity，給後端（api）使用。通則見「entity 與 api 規範」（docs/design/entity與api規範.md）。資料表見「資料結構初稿」（docs/design/資料結構初稿.md）的 `feedAcceptances`。輸出的 model 欄位見「model 查表」（docs/design/models.md）。
> 使用的 api：`FeedAcceptanceApi`（docs/design/api/feed_acceptance.md）

---

## 快速查表

| 方法 | 用途 |
|---|---|
| `query` | 讀取一筆接受度 |
| `watchQuery` | 監看一筆接受度 |
| `list` | 讀取接受度的列表 |
| `watchList` | 監看接受度的列表 |
| `create` | 新增一筆接受度 |
| `update` | 更新一筆接受度的欄位 |
| `delete` | 刪除一筆接受度 |

- entity 不檢查輸入，也不包裝錯誤。資料庫的例外原樣拋出，由 api 處理
- 同一組 `feedID`、`catID` 最多只有一筆（資料表的 unique 限制）。要找「這隻貓對這款飼料」的那一筆時，以 `list` 同時給 `feedID` 與 `catID`，結果是 0 筆或 1 筆
- 接受度與備註都是 `null` 的資料不會自動刪除

## 詳細說明

### `query`

#### 方法說明

讀取一筆接受度。

```dart
Future<FeedAcceptance?> query(int feedAcptID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedAcptID` | `int` | 要讀取的接受度 |

#### 輸出參數

`Future<FeedAcceptance?>`，這筆接受度的 `FeedAcceptance`（model 欄位見 docs/design/models.md）。資料不存在時為 `null`。

### `watchQuery`

#### 方法說明

監看一筆接受度。`feedAcceptances` 表有變動時，重新查詢並送出結果。

```dart
Stream<FeedAcceptance?> watchQuery(int feedAcptID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedAcptID` | `int` | 要監看的接受度 |

#### 輸出參數

`Stream<FeedAcceptance?>`，每次送出這筆接受度目前的 `FeedAcceptance`（model 欄位見 docs/design/models.md）。資料不存在時送出 `null`。

### `list`

#### 方法說明

讀取接受度的列表。

```dart
Future<List<FeedAcceptance>> list({int? feedID, int? catID, int? pageNo, int? pageSize})
```

- 排序：`feedID` 由小到大。`feedID` 相同時，`catID` 由小到大
- 條件之間是「而且」的關係

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedID` | `int?` | 選填。只列這款飼料的接受度。`null` 表示不篩選 |
| `catID` | `int?` | 選填。只列這隻貓的接受度。`null` 表示不篩選 |
| `pageNo` | `int?` | 選填。第幾頁，從 1 開始。`null` 表示第 1 頁。沒有 `pageSize` 時不使用 |
| `pageSize` | `int?` | 選填。一頁幾筆。`null` 表示不分頁，取全部 |

#### 輸出參數

`Future<List<FeedAcceptance>>`，符合條件的 `FeedAcceptance` 列表（model 欄位見 docs/design/models.md）。沒有符合的接受度時為空列表。

### `watchList`

#### 方法說明

監看接受度的列表。`feedAcceptances` 表有變動時，重新查詢並送出結果。排序與條件和 `list` 相同。

```dart
Stream<List<FeedAcceptance>> watchList({int? feedID, int? catID})
```

- 刪除飼料或貓時，依外鍵連鎖刪除的接受度也會送出新的結果，因為 drift 依外鍵的 `onDelete: KeyAction.cascade` 通知監看的查詢

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedID` | `int?` | 選填。同 `list` |
| `catID` | `int?` | 選填。同 `list` |

#### 輸出參數

`Stream<List<FeedAcceptance>>`，每次送出符合條件的 `FeedAcceptance` 列表（model 欄位見 docs/design/models.md）。沒有符合的接受度時送出空列表。

### `create`

#### 方法說明

新增一筆接受度。同一組 `feedID`、`catID` 已經有資料時，資料庫會拋出 unique 限制的例外。

```dart
Future<int> create({required int feedID, required int catID, String? acceptanceOptText, String? note})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedID` | `int` | 必填。所屬的飼料 |
| `catID` | `int` | 必填。評價的貓 |
| `acceptanceOptText` | `String?` | 選填。接受度的選項文字，照原樣寫入。沒給時存 `null`（未評價） |
| `note` | `String?` | 選填。接受度備註，照原樣寫入。沒給時存 `null` |

#### 輸出參數

`Future<int>`，新增的接受度的 `feedAcptID`。

### `update`

#### 方法說明

更新一筆接受度。沒給的欄位不更新。所屬的飼料與貓不能修改。

```dart
Future<int> update(int feedAcptID, {
  String? acceptanceOptText, bool clearAcceptanceOptText = false,
  String? note, bool clearNote = false,
})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedAcptID` | `int` | 要更新的接受度 |
| `acceptanceOptText` | `String?` | 選填。新的接受度的選項文字。`null` 表示不更新 |
| `clearAcceptanceOptText` | `bool` | 選填，預設 `false`。`true` 表示把 `acceptanceOptText` 清成 `null`（回到未評價）。和 `acceptanceOptText` 同時給值時，以 `acceptanceOptText` 為準 |
| `note` | `String?` | 選填。新的接受度備註。`null` 表示不更新 |
| `clearNote` | `bool` | 選填，預設 `false`。`true` 表示把 `note` 清成 `null`。和 `note` 同時給值時，以 `note` 為準 |

#### 輸出參數

`Future<int>`，影響的筆數。更新成功為 1。資料不存在，或沒有任何要更新的欄位時為 0。

### `delete`

#### 方法說明

刪除一筆接受度。

```dart
Future<int> delete(int feedAcptID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedAcptID` | `int` | 要刪除的接受度 |

#### 輸出參數

`Future<int>`，影響的筆數。刪除成功為 1，資料不存在為 0。
