# FeedAcceptanceApi

> 專案名稱：喵誌（MeowLog）
> 類別：`FeedAcceptanceApi`（`api/feed_acceptance_api.dart`）
> 最後修訂：2026/10/25（M3-2）
> 說明：貓對飼料的接受度的 api，給前端（畫面）使用。通則見「entity 與 api 規範」（docs/design/entity與api規範.md）。使用的 entity 見 `FeedAcceptanceEntity`（docs/design/entity/feed_acceptance.md）、`FeedEntity`（docs/design/entity/feed.md）、`CatEntity`（docs/design/entity/cat.md）。輸出的 model 欄位見「model 查表」（docs/design/models.md）。
> 使用的畫面：飼料列表（`feed_list`，docs/design/screens/feed_list/README.md）、飼料詳細頁（`feed_detail`，docs/design/screens/feed_detail/README.md）

---

# 第一部分：使用方式

給呼叫 `FeedAcceptanceApi` 的一方：有哪些方法、怎麼呼叫、回傳什麼、可能拋出哪些錯誤碼。

## 快速查表

| 方法 | 用途 |
|---|---|
| `watchList` | 監看接受度的列表（全部，或一款飼料的） |
| `setAcceptance` | 設定一隻貓對一款飼料的接受度 |
| `clearAcceptance` | 清除一隻貓對一款飼料的接受度，回到未評價 |
| `setNote` | 設定或刪除一隻貓對一款飼料的接受度備註 |

- 寫入的方法以「飼料與貓」指定，不需要知道接受度的資料存不存在。還沒有資料時，由 api 新增
- 沒有接受度、也沒有備註的貓，可能有資料、也可能沒有。判斷「已評價」「有備註」時，看 `FeedAcceptance.acceptanceOptText`、`FeedAcceptance.note` 是不是 `null`，不要以資料存不存在判斷

## 方法

### `watchList`

#### 方法說明

監看接受度的列表。任何一筆接受度有變動時，送出變動後的完整列表。

```dart
Stream<List<FeedAcceptance>> watchList({int? feedID})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedID` | `int?` | 選填。只列這款飼料的接受度。`null` 表示列出全部。有給時必須 ≥ 1，且這款飼料存在 |

#### 輸出參數

`Stream<List<FeedAcceptance>>`，每次送出符合條件的 `FeedAcceptance` 列表（model 欄位見 docs/design/models.md），依 `feedID` 由小到大，相同時依 `catID` 由小到大。沒有符合的接受度時送出空列表。

有給 `feedID` 時，監看途中這款飼料被刪除，`Stream` 會送出 `FeedAcceptanceErrorCode.invalidFeedID`。

#### 錯誤

錯誤經由 `Stream` 送出，不在呼叫時拋出。錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `FeedAcceptanceErrorCode.invalidFeedID` |
| `CommonErrorCode.internal` |

### `setAcceptance`

#### 方法說明

設定一隻貓對一款飼料的接受度。已經有評價時，直接覆蓋。

```dart
Future<void> setAcceptance({required int feedID, required int catID, required String acceptanceOptText})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedID` | `int` | 必填。飼料。必須 ≥ 1，且資料存在 |
| `catID` | `int` | 必填。貓。必須 ≥ 1，且資料存在。已封存的貓也可以設定 |
| `acceptanceOptText` | `String` | 必填。接受度的選項文字。存入前去掉前後空白，去掉後不可為空字串。不檢查是不是目前的選項之一 |

#### 輸出參數

`Future<void>`，完成時沒有回傳值。

#### 錯誤

錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `FeedAcceptanceErrorCode.invalidFeedID` |
| `FeedAcceptanceErrorCode.invalidCatID` |
| `FeedAcceptanceErrorCode.invalidAcceptanceOptText` |
| `CommonErrorCode.internal` |

### `clearAcceptance`

#### 方法說明

清除一隻貓對一款飼料的接受度，回到未評價。備註不受影響。

```dart
Future<void> clearAcceptance({required int feedID, required int catID})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedID` | `int` | 必填。飼料。必須 ≥ 1，且資料存在 |
| `catID` | `int` | 必填。貓。必須 ≥ 1，且資料存在 |

#### 輸出參數

`Future<void>`，完成時沒有回傳值。

#### 錯誤

錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `FeedAcceptanceErrorCode.invalidFeedID` |
| `FeedAcceptanceErrorCode.invalidCatID` |
| `FeedAcceptanceErrorCode.notRated` |
| `CommonErrorCode.internal` |

### `setNote`

#### 方法說明

設定一隻貓對一款飼料的接受度備註。已經有備註時，直接覆蓋。接受度不受影響。

```dart
Future<void> setNote({required int feedID, required int catID, required String note})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedID` | `int` | 必填。飼料。必須 ≥ 1，且資料存在 |
| `catID` | `int` | 必填。貓。必須 ≥ 1，且資料存在。已封存的貓也可以設定 |
| `note` | `String` | 必填。備註。存入前去掉前後空白。去掉後是空字串時，刪除備註。本來就沒有備註時，照樣成功 |

#### 輸出參數

`Future<void>`，完成時沒有回傳值。

#### 錯誤

錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `FeedAcceptanceErrorCode.invalidFeedID` |
| `FeedAcceptanceErrorCode.invalidCatID` |
| `CommonErrorCode.internal` |

## 錯誤碼總表

### `FeedAcceptanceErrorCode`

| 錯誤碼 | 說明 |
|---|---|
| `invalidFeedID` | `feedID` 必須大於等於 1，且這款飼料必須存在 |
| `invalidCatID` | `catID` 必須大於等於 1，且這隻貓必須存在 |
| `invalidAcceptanceOptText` | `acceptanceOptText` 去掉前後空白後不可是空字串 |
| `notRated` | 這隻貓對這款飼料還沒有評價，不可清除 |

`CommonErrorCode` 見「entity 與 api 規範」第 4 段。

---

# 第二部分：實作

給實作與維護 `FeedAcceptanceApi` 的人：設計的理由、判斷規則與每個方法的處理流程。

## 設計

**依賴**（從建構子傳入）

| 依賴 | 用途 |
|---|---|
| `FeedAcceptanceEntity` | 讀寫 `feedAcceptances` |
| `FeedEntity` | 確認飼料存在 |
| `CatEntity` | 確認貓存在 |

**找出那一筆**
- 以 `FeedAcceptanceEntity.list(feedID: feedID, catID: catID)` 找出「這隻貓對這款飼料」的接受度。因為資料表的 unique 限制，結果是 0 筆或 1 筆
- 寫成私有方法 `_findAcceptance(feedID, catID)`，回傳 `FeedAcceptance?`

**不刪除資料**
- 接受度與備註都清空時，資料保留不刪除，`clearAcceptance`、`setNote` 都只用 `FeedAcceptanceEntity.update()` 清成 `null`
- 因為畫面的規則都看欄位的值，空的資料不影響結果。不刪除的話，`clearAcceptance`、`setNote` 不用判斷另一個欄位是不是也是空的

**不限制的事**
- 飼料沒有開始日（囤糧）也可以設定。囤糧不顯示接受度是畫面的取捨，資料上先評分也合理，例如以前吃過
- 已封存的貓也可以設定
- `acceptanceOptText` 不檢查是不是目前的選項之一，理由和 `FeedApi` 的 `feedGranuleOptText` 相同（docs/design/api/feed.md 的「不檢查選項」）

**`clearAcceptance` 的 `notRated`**
- 比照 `CatApi.setArchived()` 已經是指定的狀態時拋出錯誤（`alreadyArchived`、`notArchived`）
- `setAcceptance`、`setNote` 設成和目前相同的值時，照樣寫入，不算錯誤，因為它們是「設定」，不是「切換狀態」

## 處理流程

每個方法的處理流程依順序執行。「錯誤」是這一步拋出的錯誤碼，空著代表這一步不會拋出特定的錯誤碼。每一步都可能拋出 `CommonErrorCode.internal`（例如 entity 拋出的例外），表格只列有特定情境的。

### `watchList`

| 區塊 | 處理 | 錯誤 |
|---|---|---|
| `checkIn` | 有給 `feedID` 時，`feedID` ≥ 1 | `FeedAcceptanceErrorCode.invalidFeedID` |
| `run` | 沒給 `feedID` 時，以 `yield*` 轉送 `FeedAcceptanceEntity.watchList()` | |
| `checkPermission`（每次送出） | 有給 `feedID` 時，以 `await for` 處理 `FeedAcceptanceEntity.watchList(feedID: feedID)` 每次送出的結果，先以 `FeedEntity.query()` 確認這款飼料存在 | 不存在時 `FeedAcceptanceErrorCode.invalidFeedID` |
| `run`（每次送出） | 送出列表 | |

- 監看途中刪除飼料時，接受度的監看會被通知到，即使這款飼料沒有任何接受度也一樣。因為 drift 依外鍵的 `onDelete: KeyAction.cascade`，刪除 `feeds` 時會通知監看 `feedAcceptances` 的查詢

### `setAcceptance`

| 區塊 | 處理 | 錯誤 |
|---|---|---|
| `checkIn` | `feedID` ≥ 1 | `FeedAcceptanceErrorCode.invalidFeedID` |
| `checkIn` | `catID` ≥ 1 | `FeedAcceptanceErrorCode.invalidCatID` |
| `checkIn` | `acceptanceOptText` 去掉前後空白後不是空字串 | `FeedAcceptanceErrorCode.invalidAcceptanceOptText` |
| `checkPermission` | 以 `FeedEntity.query()` 確認飼料存在 | 不存在時 `FeedAcceptanceErrorCode.invalidFeedID` |
| `checkPermission` | 以 `CatEntity.query()` 確認貓存在 | 不存在時 `FeedAcceptanceErrorCode.invalidCatID` |
| `checkPermission` | 以 `_findAcceptance()` 找出那一筆 | |
| `run` | 有那一筆時，`FeedAcceptanceEntity.update(feedAcptID, acceptanceOptText: ...)`。沒有時，`FeedAcceptanceEntity.create(feedID: ..., catID: ..., acceptanceOptText: ...)` | |

### `clearAcceptance`

| 區塊 | 處理 | 錯誤 |
|---|---|---|
| `checkIn` | `feedID` ≥ 1 | `FeedAcceptanceErrorCode.invalidFeedID` |
| `checkIn` | `catID` ≥ 1 | `FeedAcceptanceErrorCode.invalidCatID` |
| `checkPermission` | 以 `FeedEntity.query()` 確認飼料存在 | 不存在時 `FeedAcceptanceErrorCode.invalidFeedID` |
| `checkPermission` | 以 `CatEntity.query()` 確認貓存在 | 不存在時 `FeedAcceptanceErrorCode.invalidCatID` |
| `checkPermission` | 以 `_findAcceptance()` 找出那一筆，而且 `acceptanceOptText` 不是 `null` | 沒有那一筆，或 `acceptanceOptText` 是 `null` 時 `FeedAcceptanceErrorCode.notRated` |
| `run` | `FeedAcceptanceEntity.update(feedAcptID, clearAcceptanceOptText: true)` | |

### `setNote`

| 區塊 | 處理 | 錯誤 |
|---|---|---|
| `checkIn` | `feedID` ≥ 1 | `FeedAcceptanceErrorCode.invalidFeedID` |
| `checkIn` | `catID` ≥ 1 | `FeedAcceptanceErrorCode.invalidCatID` |
| `checkPermission` | 以 `FeedEntity.query()` 確認飼料存在 | 不存在時 `FeedAcceptanceErrorCode.invalidFeedID` |
| `checkPermission` | 以 `CatEntity.query()` 確認貓存在 | 不存在時 `FeedAcceptanceErrorCode.invalidCatID` |
| `checkPermission` | 以 `_findAcceptance()` 找出那一筆 | |
| `run` | `note` 去掉前後空白後不是空字串時：有那一筆就 `FeedAcceptanceEntity.update(feedAcptID, note: ...)`，沒有就 `FeedAcceptanceEntity.create(feedID: ..., catID: ..., note: ...)` | |
| `run` | `note` 去掉前後空白後是空字串時：有那一筆就 `FeedAcceptanceEntity.update(feedAcptID, clearNote: true)`，沒有就什麼都不做 | |
