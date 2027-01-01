# FeedApi

> 專案名稱：喵誌（MeowLog）
> 類別：`FeedApi`（`api/feed_api.dart`）
> 最後修訂：2026/10/25（M3-2）
> 說明：飼料的 api，給前端（畫面）使用。通則見「entity 與 api 規範」（docs/design/entity與api規範.md）。使用的 entity 見 `FeedEntity`（docs/design/entity/feed.md）與 `FeedTrans`（docs/design/entity/trans/feed.md）。輸出的 model 欄位見「model 查表」（docs/design/models.md）。
> 使用的畫面：飼料列表（`feed_list`，docs/design/screens/feed_list/README.md）、飼料詳細頁（`feed_detail`，docs/design/screens/feed_detail/README.md）

---

# 第一部分：使用方式

給呼叫 `FeedApi` 的一方：有哪些方法、怎麼呼叫、回傳什麼、可能拋出哪些錯誤碼。

## 快速查表

| 方法 | 用途 |
|---|---|
| `watchView` | 監看一款飼料的資料 |
| `watchList` | 監看一種分類的飼料列表（囤糧、正在食用、歷史） |
| `list` | 讀取一種分類的飼料列表，只讀一次 |
| `create` | 新增一款飼料 |
| `update` | 修改一款飼料 |
| `delete` | 永久刪除一款飼料與各貓的接受度 |
| `endCurrentFeeds` | 結束正在食用、而且開始日不晚於指定日期的所有飼料 |

## 用詞

飼料依日期分成三類，以 `FeedStatus`（`constants/feed_status.dart`）表示：

| 分類 | `FeedStatus` | 條件 |
|---|---|---|
| 囤糧 | `FeedStatus.stock` | 沒有開始日 |
| 正在食用 | `FeedStatus.current` | 有開始日，沒有結束日 |
| 歷史 | `FeedStatus.history` | 有開始日，也有結束日 |

## 同時結束其他飼料的建議呼叫順序

替一款飼料填上開始日、要同時結束其他正在食用的飼料時，依下列順序呼叫。這個順序的前提是這款目前不是正在食用，也就是新增，或這款目前是囤糧：
1. 呼叫 `endCurrentFeeds(endDate: 這款的開始日)`
2. 成功後，再呼叫 `create` 或 `update` 儲存這款

- 第 1 步失敗時，什麼都沒有改變，可以直接重試
- 第 1 步成功、第 2 步失敗時，其他飼料已經結束，這款還沒儲存。重試時只需要重新儲存這款
- 這款已經是正在食用時，`endCurrentFeeds` 也會把它結束，因為它同樣符合條件

## 方法

### `watchView`

#### 方法說明

監看一款飼料的資料。這款飼料的資料有變動時，送出變動後的資料。

```dart
Stream<Feed> watchView(int feedID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedID` | `int` | 要監看的飼料。必須 ≥ 1，且資料存在 |

#### 輸出參數

`Stream<Feed>`，每次送出這款飼料目前的 `Feed`（model 欄位見 docs/design/models.md）。監看途中這款飼料被刪除時，`Stream` 會送出 `FeedErrorCode.invalidID`。

#### 錯誤

錯誤經由 `Stream` 送出，不在呼叫時拋出。錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `FeedErrorCode.invalidID` |
| `CommonErrorCode.internal` |

### `watchList`

#### 方法說明

監看一種分類的飼料列表。任何一款飼料的資料有變動時，送出變動後的完整列表。

```dart
Stream<List<Feed>> watchList({required FeedStatus status})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `status` | `FeedStatus` | 必填。要列出的分類，見「用詞」 |

#### 輸出參數

`Stream<List<Feed>>`，每次送出這個分類的所有飼料的 `Feed` 列表（model 欄位見 docs/design/models.md）。沒有符合的飼料時送出空列表。

排序：
- 正在食用、歷史：開始日由新到舊，同一天時 `feedID` 大的在前面
- 囤糧：`feedID` 由大到小，也就是後登錄的在前面

#### 錯誤

錯誤經由 `Stream` 送出。錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `CommonErrorCode.internal` |

### `list`

#### 方法說明

讀取一種分類的飼料列表，只讀一次，不監看。

```dart
Future<List<Feed>> list({required FeedStatus status, int? pageNo, int? pageSize})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `status` | `FeedStatus` | 必填。要列出的分類，見「用詞」 |
| `pageNo` | `int?` | 選填。第幾頁，從 1 開始。`null` 表示第 1 頁。指定時必須指定 `pageSize` |
| `pageSize` | `int?` | 選填。一頁幾筆。`null` 表示不分頁，取全部 |

#### 輸出參數

`Future<List<Feed>>`，這個分類的飼料的 `Feed` 列表（model 欄位見 docs/design/models.md）。沒有符合的飼料時為空列表。排序和 `watchList` 相同。

#### 錯誤

錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `CommonErrorCode.invalidPagination` |
| `CommonErrorCode.internal` |

### `create`

#### 方法說明

新增一款飼料。

```dart
Future<int> create({required String foodName, DateTime? startDate, DateTime? endDate, String? feedGranuleOptText, String? note})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `foodName` | `String` | 必填。品牌／品名。存入前去掉前後空白，去掉後不可為空字串 |
| `startDate` | `DateTime?` | 選填。開始吃的日期，只取日期部分。不可是未來的日期 |
| `endDate` | `DateTime?` | 選填。結束吃的日期，只取日期部分。不可是未來的日期，不可早於 `startDate`。有 `endDate` 時必須有 `startDate` |
| `feedGranuleOptText` | `String?` | 選填。飼料顆粒大小的選項文字。存入前去掉前後空白，去掉後是空字串時存成「沒有填」。不檢查是不是目前的選項之一 |
| `note` | `String?` | 選填。備註。存入前去掉前後空白，去掉後是空字串時存成「沒有填」 |

「未來的日期」以手機目前時區的今天判斷。

#### 輸出參數

`Future<int>`，新增的飼料的 `feedID`。

#### 錯誤

錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `FeedErrorCode.invalidFoodName` |
| `FeedErrorCode.invalidStartDate` |
| `FeedErrorCode.invalidEndDate` |
| `CommonErrorCode.internal` |

### `update`

#### 方法說明

修改一款飼料。沒給的欄位不修改。

```dart
Future<void> update(int feedID, {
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
| `feedID` | `int` | 要修改的飼料。必須 ≥ 1，且資料存在 |
| `foodName` | `String?` | 選填。新的品牌／品名。`null` 表示不修改。存入前去掉前後空白，去掉後不可為空字串 |
| `startDate` | `DateTime?` | 選填。新的開始吃的日期。`null` 表示不修改 |
| `clearStartDate` | `bool` | 選填，預設 `false`。`true` 表示把開始日清成「沒有填」。不可和 `startDate` 同時給值 |
| `endDate` | `DateTime?` | 選填。新的結束吃的日期。`null` 表示不修改 |
| `clearEndDate` | `bool` | 選填，預設 `false`。`true` 表示把結束日清成「沒有填」。不可和 `endDate` 同時給值 |
| `feedGranuleOptText` | `String?` | 選填。新的飼料顆粒大小的選項文字。`null` 表示不修改。去掉前後空白後是空字串時，清成「沒有填」 |
| `clearFeedGranuleOptText` | `bool` | 選填，預設 `false`。`true` 表示把顆粒大小清成「沒有填」。不可和 `feedGranuleOptText` 同時給值 |
| `note` | `String?` | 選填。新的備註。`null` 表示不修改。去掉前後空白後是空字串時，清成「沒有填」 |
| `clearNote` | `bool` | 選填，預設 `false`。`true` 表示把備註清成「沒有填」。不可和 `note` 同時給值 |

- `feedID` 以外的參數至少要給一個
- 日期的規則和 `create` 相同，以修改後的值判斷。例如只清除開始日，但已儲存的結束日還在，也違反「有 `endDate` 時必須有 `startDate`」

#### 輸出參數

`Future<void>`，完成時沒有回傳值。

#### 錯誤

錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `FeedErrorCode.invalidID` |
| `FeedErrorCode.invalidFoodName` |
| `FeedErrorCode.invalidStartDate` |
| `FeedErrorCode.invalidEndDate` |
| `FeedErrorCode.startDateConflict` |
| `FeedErrorCode.endDateConflict` |
| `FeedErrorCode.feedGranuleOptTextConflict` |
| `FeedErrorCode.noteConflict` |
| `CommonErrorCode.noFieldToUpdate` |
| `CommonErrorCode.internal` |

### `delete`

#### 方法說明

永久刪除一款飼料，以及各貓對它的接受度與備註。刪除後無法復原。之前用 `endCurrentFeeds` 結束的飼料，不會因此恢復。

```dart
Future<void> delete(int feedID)
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedID` | `int` | 要刪除的飼料。必須 ≥ 1，且資料存在 |

#### 輸出參數

`Future<void>`，完成時沒有回傳值。

#### 錯誤

錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `FeedErrorCode.invalidID` |
| `CommonErrorCode.internal` |

### `endCurrentFeeds`

#### 方法說明

結束所有正在食用、而且開始日不晚於 `endDate` 的飼料，結束日設為 `endDate`。符合條件的飼料全部結束，不會排除任何一款。這些飼料一起成功或一起失敗，不會只結束其中幾款。沒有符合的飼料時什麼都不做，不算錯誤。

```dart
Future<void> endCurrentFeeds({required DateTime endDate})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `endDate` | `DateTime` | 必填。結束日，只取日期部分。不可是未來的日期 |

#### 輸出參數

`Future<void>`，完成時沒有回傳值。

#### 錯誤

錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `FeedErrorCode.invalidEndDate` |
| `CommonErrorCode.internal` |

## 錯誤碼總表

### `FeedErrorCode`

| 錯誤碼 | 說明 |
|---|---|
| `invalidID` | `feedID` 必須大於等於 1，且這筆資料必須存在 |
| `invalidFoodName` | `foodName` 去掉前後空白後不可是空字串 |
| `invalidStartDate` | `startDate` 不可是未來的日期 |
| `invalidEndDate` | `endDate` 不可是未來的日期。`create`、`update` 另外要求 `endDate` 不可早於 `startDate`，有 `endDate` 時必須有 `startDate`，`update` 以修改後的值判斷 |
| `startDateConflict` | 不可同時指定 `startDate` 和 `clearStartDate: true` |
| `endDateConflict` | 不可同時指定 `endDate` 和 `clearEndDate: true` |
| `feedGranuleOptTextConflict` | 不可同時指定 `feedGranuleOptText` 和 `clearFeedGranuleOptText: true` |
| `noteConflict` | 不可同時指定 `note` 和 `clearNote: true` |

- `invalidEndDate` 的 `detail` 寫出違反的是哪一條
- `CommonErrorCode` 見「entity 與 api 規範」第 4 段

---

# 第二部分：實作

給實作與維護 `FeedApi` 的人：設計的理由、判斷規則與每個方法的處理流程。

## 設計

**依賴**（從建構子傳入）

| 依賴 | 用途 |
|---|---|
| `FeedEntity` | 讀寫 `feeds` |
| `FeedTrans` | `endCurrentFeeds` 在一個 transaction 裡結束多款飼料 |

**分工**
- 判斷飼料的分類是 api 的工作。`FeedEntity` 只提供單純的條件，由 api 組合
- 結束其他飼料拆成獨立的 `endCurrentFeeds`，不做成 `create`、`update` 的參數。因為以「這款飼料」為準的話，畫面只能在儲存之後呼叫，儲存成功、結束失敗時，畫面上的勾選項已經消失，無法重試
- `endCurrentFeeds` 以日期為準，不需要知道是哪一款觸發的，也就不需要排除自己

**日期**
- 「今天」用 `clock.now()` 的本地日期。測試時用 `clock` 套件的 `withClock` 固定
- 參數的 `DateTime` 只取年月日比較，例如今天晚上 11 點不算未來的日期

**不檢查選項**
- `feedGranuleOptText` 不檢查是不是目前的選項之一。因為存的是選項文字的快照，v1.1 修改選項之後，舊飼料的文字就不在選項裡，而畫面每次儲存都會送出所有欄位，檢查的話舊飼料就無法修改

## 分類的條件

`list`、`watchList` 依 `status` 呼叫 `FeedEntity.list()`、`FeedEntity.watchList()` 的條件：

| `status` | 條件 |
|---|---|
| `FeedStatus.stock` | `hasStartDate: false` |
| `FeedStatus.current` | `hasStartDate: true`、`hasEndDate: false` |
| `FeedStatus.history` | `hasStartDate: true`、`hasEndDate: true` |

排序由 `FeedEntity` 固定，三種分類都符合第一部分的排序。

## 處理流程

每個方法的處理流程依順序執行。「錯誤」是這一步拋出的錯誤碼，空著代表這一步不會拋出特定的錯誤碼。每一步都可能拋出 `CommonErrorCode.internal`（例如 entity 拋出的例外），表格只列有特定情境的。

### `watchView`

| 區塊 | 處理 | 錯誤 |
|---|---|---|
| `checkIn` | `feedID` ≥ 1 | `FeedErrorCode.invalidID` |
| `checkPermission`（每次送出） | `FeedEntity.watchQuery()` 送出的不是 `null` | `FeedErrorCode.invalidID` |
| `run`（每次送出） | 送出 `Feed` | |

### `watchList`

| 區塊 | 處理 | 錯誤 |
|---|---|---|
| `run` | 依「分類的條件」，以 `yield*` 轉送 `FeedEntity.watchList()` | |

### `list`

| 區塊 | 處理 | 錯誤 |
|---|---|---|
| `checkArguments` | 分頁：`pageSize`、`pageNo` 有給時 ≥ 1，指定 `pageNo` 時有 `pageSize` | `CommonErrorCode.invalidPagination` |
| `run` | 依「分類的條件」與分頁，呼叫 `FeedEntity.list()` | |

### `create`

| 區塊 | 處理 | 錯誤 |
|---|---|---|
| `checkIn` | `foodName` 去掉前後空白後不是空字串 | `FeedErrorCode.invalidFoodName` |
| `checkIn` | `startDate` 不是未來的日期 | `FeedErrorCode.invalidStartDate` |
| `checkIn` | `endDate` 不是未來的日期 | `FeedErrorCode.invalidEndDate` |
| `checkArguments` | 有 `endDate` 時有 `startDate`，而且 `endDate` 不早於 `startDate` | `FeedErrorCode.invalidEndDate` |
| `run` | `feedGranuleOptText`、`note` 去掉前後空白，空字串轉成 `null`。呼叫 `FeedEntity.create()`，回傳 `feedID` | |

### `update`

| 區塊 | 處理 | 錯誤 |
|---|---|---|
| `checkIn` | `feedID` ≥ 1 | `FeedErrorCode.invalidID` |
| `checkIn` | 有給 `foodName` 時，去掉前後空白後不是空字串 | `FeedErrorCode.invalidFoodName` |
| `checkIn` | 有給 `startDate` 時，不是未來的日期 | `FeedErrorCode.invalidStartDate` |
| `checkIn` | 有給 `endDate` 時，不是未來的日期 | `FeedErrorCode.invalidEndDate` |
| `checkArguments` | 每一組 `xxx` 和 `clearXxx` 沒有同時給值 | `FeedErrorCode.startDateConflict`、`endDateConflict`、`feedGranuleOptTextConflict`、`noteConflict` |
| `checkArguments` | 至少給了一個欄位 | `CommonErrorCode.noFieldToUpdate` |
| `checkPermission` | 以 `FeedEntity.query()` 讀出這款飼料 | 不存在時 `FeedErrorCode.invalidID` |
| `checkPermission` | 以讀出的資料與參數算出修改後的 `startDate`、`endDate`。有 `endDate` 時有 `startDate`，而且 `endDate` 不早於 `startDate` | `FeedErrorCode.invalidEndDate` |
| `run` | `feedGranuleOptText`、`note` 去掉前後空白，空字串轉成 `clearXxx: true`。呼叫 `FeedEntity.update()` | |

### `delete`

| 區塊 | 處理 | 錯誤 |
|---|---|---|
| `checkIn` | `feedID` ≥ 1 | `FeedErrorCode.invalidID` |
| `checkPermission` | 以 `FeedEntity.query()` 確認這款飼料存在 | 不存在時 `FeedErrorCode.invalidID` |
| `run` | 呼叫 `FeedEntity.delete()`。接受度由外鍵的 `ON DELETE CASCADE` 一併刪除 | |

### `endCurrentFeeds`

| 區塊 | 處理 | 錯誤 |
|---|---|---|
| `checkIn` | `endDate` 不是未來的日期 | `FeedErrorCode.invalidEndDate` |
| `checkPermission` | 以 `FeedEntity.list(hasStartDate: true, hasEndDate: false, startDateTo: endDate)` 找出要結束的飼料 | |
| `run` | 有找到時，呼叫 `FeedTrans.endFeeds(找到的 feedID, endDate: endDate)`。沒找到時直接結束 | |

- 找出飼料放在 `checkPermission`，是因為它依資料庫目前的狀態讀取，而且不需要還原，不放進 transaction（「entity 與 api 規範」的 trans 通則）
