# CatEntity

> 專案名稱：喵誌（MeowLog）
> 類別：`CatEntity`（`entity/cat_entity.dart`）
> 說明：`cats` 表的 entity，給後端（api）使用。通則見「entity 與 api 規範」（docs/design/entity與api規範.md）；資料表見「資料結構初稿」（docs/design/資料結構初稿.md）的 `cats`；輸出的 model 欄位見「model 查表」（docs/design/models.md）。
> 使用的 api：`CatApi`（docs/design/api/cat.md）

---

## 快速查表

| 方法 | 用途 |
|---|---|
| `query` | 讀取一隻貓 |
| `watchQuery` | 監看一隻貓 |
| `list` | 讀取貓的列表 |
| `watchList` | 監看貓的列表 |
| `create` | 新增一隻貓 |
| `update` | 更新一隻貓的欄位 |
| `delete` | 刪除一隻貓；牠的紀錄由外鍵連鎖刪除 |

entity 不檢查輸入，也不包裝錯誤；資料庫的例外原樣拋出，由 api 處理。

## 詳細說明

### `query`

#### 方法說明

讀取一隻貓。

```dart
Future<Cat?> query(int catID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `catID` | `int` | 要讀取的貓 |

#### 輸出參數

`Future<Cat?>`，這隻貓的 `Cat`（model 欄位見 docs/design/models.md）；資料不存在時為 `null`。

### `watchQuery`

#### 方法說明

監看一隻貓；`cats` 表有變動時，重新查詢並送出結果。

```dart
Stream<Cat?> watchQuery(int catID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `catID` | `int` | 要監看的貓 |

#### 輸出參數

`Stream<Cat?>`，每次送出這隻貓目前的 `Cat`（model 欄位見 docs/design/models.md）；資料不存在時送出 `null`。

### `list`

#### 方法說明

讀取貓的列表，依 `catID` 由小到大排序。

```dart
Future<List<Cat>> list({bool? isArchived, int? pageNo, int? pageSize})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `isArchived` | `bool?` | 選填。只列封存狀態等於這個值的貓；`null` 表示不篩選 |
| `pageNo` | `int?` | 選填。第幾頁，從 1 開始；`null` 表示第 1 頁；沒有 `pageSize` 時不使用 |
| `pageSize` | `int?` | 選填。一頁幾筆；`null` 表示不分頁，取全部 |

#### 輸出參數

`Future<List<Cat>>`，符合條件的 `Cat` 列表（model 欄位見 docs/design/models.md）；沒有符合的貓時為空列表。

### `watchList`

#### 方法說明

監看貓的列表，依 `catID` 由小到大排序；`cats` 表有變動時，重新查詢並送出結果。

```dart
Stream<List<Cat>> watchList({bool? isArchived})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `isArchived` | `bool?` | 選填。只列封存狀態等於這個值的貓；`null` 表示不篩選 |

#### 輸出參數

`Stream<List<Cat>>`，每次送出符合條件的 `Cat` 列表（model 欄位見 docs/design/models.md）；沒有符合的貓時送出空列表。

### `create`

#### 方法說明

新增一隻貓。

```dart
Future<int> create({required String name, DateTime? birthDate, bool? isArchived})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `name` | `String` | 必填。名字，照原樣寫入 |
| `birthDate` | `DateTime?` | 選填。生日／領養日；沒給時存 `null` |
| `isArchived` | `bool?` | 選填。是否已封存；沒給時使用資料庫的預設值 `false` |

#### 輸出參數

`Future<int>`，新增的貓的 `catID`。

### `update`

#### 方法說明

更新一隻貓；沒給的欄位不更新。

```dart
Future<int> update(int catID, {String? name, DateTime? birthDate, bool clearBirthDate = false, bool? isArchived})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `catID` | `int` | 要更新的貓 |
| `name` | `String?` | 選填。新的名字；`null` 表示不更新 |
| `birthDate` | `DateTime?` | 選填。新的生日／領養日；`null` 表示不更新 |
| `clearBirthDate` | `bool` | 選填，預設 `false`。`true` 表示把 `birthDate` 清成 `null`；和 `birthDate` 同時給值時，以 `birthDate` 為準 |
| `isArchived` | `bool?` | 選填。新的封存狀態；`null` 表示不更新 |

#### 輸出參數

`Future<int>`，影響的筆數：更新成功為 1；資料不存在，或沒有任何要更新的欄位時為 0。

### `delete`

#### 方法說明

刪除一隻貓。依外鍵的 `ON DELETE CASCADE`，這隻貓在 `feedAcceptances`、`symptomRecords`、`waterObservations`、`excretionRecords`、`weightRecords`、`medicalRecords` 的紀錄會一併刪除。

```dart
Future<int> delete(int catID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `catID` | `int` | 要刪除的貓 |

#### 輸出參數

`Future<int>`，影響的筆數（只計算 `cats` 表）：刪除成功為 1，資料不存在為 0。
