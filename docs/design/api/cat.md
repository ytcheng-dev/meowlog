# CatApi

> 專案名稱：喵誌（MeowLog）
> 類別：`CatApi`（`api/cat_api.dart`）
> 最後修訂：2026/12/23（M4-3b）
> 說明：貓咪的 api，給前端（畫面）使用。通則見「entity 與 api 規範」（docs/design/entity與api規範.md）；使用的 entity 見 `CatEntity`（docs/design/entity/cat.md）；輸出的 model 欄位見「model 查表」（docs/design/models.md）。
> 使用的畫面：貓咪總覽（`cat_overview`，docs/design/screens/cat_overview/README.md）、貓咪個人頁（`cat_profile`，docs/design/screens/cat_profile/README.md）、飼料列表（`feed_list`，docs/design/screens/feed_list/README.md）、飼料詳細頁（`feed_detail`，docs/design/screens/feed_detail/README.md）、紀錄表單（`record_form`，docs/design/screens/record_form/README.md）

---

# 第一部分：使用方式

給呼叫 `CatApi` 的一方：有哪些方法、怎麼呼叫、回傳什麼、可能拋出哪些錯誤碼。

## 快速查表

| 方法 | 用途 |
|---|---|
| `view` | 讀取一隻貓的資料，只讀一次 |
| `watchView` | 監看一隻貓的資料 |
| `watchList` | 監看貓的列表（全部、未封存或已封存） |
| `create` | 新增一隻貓 |
| `update` | 修改一隻貓的名字、生日／領養日 |
| `setArchived` | 封存或取消封存一隻貓 |
| `delete` | 永久刪除一隻貓與牠的所有紀錄 |

## 方法

### `view`

#### 方法說明

讀取一隻貓的資料，只讀一次，不監看。

```dart
Future<Cat> view(int catID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `catID` | `int` | 要讀取的貓；必須 ≥ 1，且資料存在 |

#### 輸出參數

`Future<Cat>`，這隻貓的 `Cat`（model 欄位見 docs/design/models.md）。

#### 錯誤

錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `CatErrorCode.invalidID` |
| `CommonErrorCode.internal` |

### `watchView`

#### 方法說明

監看一隻貓的資料；這隻貓的資料有變動時，送出變動後的資料。

```dart
Stream<Cat> watchView(int catID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `catID` | `int` | 要監看的貓；必須 ≥ 1，且資料存在 |

#### 輸出參數

`Stream<Cat>`，每次送出這隻貓目前的 `Cat`（model 欄位見 docs/design/models.md）。監看途中這隻貓被刪除時，`Stream` 會送出 `CatErrorCode.invalidID`。

#### 錯誤

錯誤經由 `Stream` 送出，不在呼叫時拋出。錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `CatErrorCode.invalidID` |
| `CommonErrorCode.internal` |

### `watchList`

#### 方法說明

監看貓的列表；任何一隻貓的資料有變動時，送出變動後的完整列表。

```dart
Stream<List<Cat>> watchList({bool? isArchived})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `isArchived` | `bool?` | 選填。`false`：只列未封存的貓；`true`：只列已封存的貓；`null`：列出全部 |

#### 輸出參數

`Stream<List<Cat>>`，每次送出符合條件的所有貓的 `Cat` 列表（model 欄位見 docs/design/models.md），依 `catID` 由小到大排序（即新增的順序）；沒有符合的貓時送出空列表。

#### 錯誤

錯誤經由 `Stream` 送出。錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `CommonErrorCode.internal` |

### `create`

#### 方法說明

新增一隻貓；新增的貓一律是未封存。

```dart
Future<int> create({required String name, DateTime? birthDate})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `name` | `String` | 必填。名字；存入前去掉前後空白，去掉後不可為空字串；不檢查是否和其他貓重複 |
| `birthDate` | `DateTime?` | 選填。生日／領養日，只取日期部分；不限制日期上限 |

#### 輸出參數

`Future<int>`，新增的貓的 `catID`。

#### 錯誤

錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `CatErrorCode.invalidName` |
| `CommonErrorCode.internal` |

### `update`

#### 方法說明

修改一隻貓的名字、生日／領養日；沒給的欄位不修改。封存請使用 `setArchived`。

```dart
Future<void> update(int catID, {String? name, DateTime? birthDate, bool clearBirthDate = false})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `catID` | `int` | 要修改的貓；必須 ≥ 1，且資料存在 |
| `name` | `String?` | 選填。新的名字；`null` 表示不修改。存入前去掉前後空白，去掉後不可為空字串 |
| `birthDate` | `DateTime?` | 選填。新的生日／領養日；`null` 表示不修改 |
| `clearBirthDate` | `bool` | 選填，預設 `false`。`true` 表示把生日／領養日清成「沒有填」；不可和 `birthDate` 同時給值 |

`name`、`birthDate`、`clearBirthDate` 至少要給一個。

#### 輸出參數

`Future<void>`，完成時沒有回傳值。

#### 錯誤

錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `CatErrorCode.invalidID` |
| `CatErrorCode.invalidName` |
| `CatErrorCode.birthDateConflict` |
| `CommonErrorCode.noFieldToUpdate` |
| `CommonErrorCode.internal` |

### `setArchived`

#### 方法說明

封存或取消封存一隻貓。已經是指定的狀態時，視為錯誤。

```dart
Future<void> setArchived(int catID, {required bool isArchived})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `catID` | `int` | 要設定的貓；必須 ≥ 1，且資料存在 |
| `isArchived` | `bool` | 必填。`true`：封存；`false`：取消封存 |

#### 輸出參數

`Future<void>`，完成時沒有回傳值。

#### 錯誤

錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `CatErrorCode.invalidID` |
| `CatErrorCode.alreadyArchived` |
| `CatErrorCode.notArchived` |
| `CommonErrorCode.internal` |

### `delete`

#### 方法說明

永久刪除一隻貓，以及牠的所有紀錄（接受度、症狀、飲水、排泄、體重、就醫紀錄）；刪除後無法復原。

```dart
Future<void> delete(int catID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `catID` | `int` | 要刪除的貓；必須 ≥ 1，且資料存在 |

#### 輸出參數

`Future<void>`，完成時沒有回傳值。

#### 錯誤

錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `CatErrorCode.invalidID` |
| `CommonErrorCode.internal` |

## 錯誤碼總表

### `CatErrorCode`

| 錯誤碼 | 說明 |
|---|---|
| `invalidID` | `catID` 必須大於等於 1，且這筆資料必須存在 |
| `invalidName` | `name` 去掉前後空白後不可是空字串 |
| `birthDateConflict` | 不可同時指定 `birthDate` 和 `clearBirthDate: true` |
| `alreadyArchived` | 這隻貓已經是封存狀態，不可再封存 |
| `notArchived` | 這隻貓不是封存狀態，不可取消封存 |

`CommonErrorCode` 見「entity 與 api 規範」第 4 段。
