# FeedTrans

> 專案名稱：喵誌（MeowLog）
> 類別：`FeedTrans`（`entity/trans/feed_trans.dart`）
> 最後修訂：2026/10/25（M3-2）
> 說明：飼料相關的 transaction，給後端（api）使用。trans 的通則見「entity 與 api 規範」（docs/design/entity與api規範.md）。使用的 entity 見 `FeedEntity`（docs/design/entity/feed.md）。
> 使用的 api：`FeedApi`（docs/design/api/feed.md）

---

## 快速查表

| 方法 | 用途 |
|---|---|
| `endFeeds` | 把指定的幾款飼料的結束日設成同一個日期 |

- 每個方法在一個 transaction 裡依序呼叫 `FeedEntity` 的方法。任何一步拋出例外時，這個方法裡的寫入全部還原，例外原樣拋出，由 api 處理
- 不檢查輸入，不讀取資料，也不判斷要結束哪些飼料。要結束的飼料與結束日都由 api 準備好再傳入
- 不檢查 `FeedEntity.update()` 回傳的影響筆數。指定的飼料是否存在，由 api 在呼叫前確認

## 詳細說明

### `endFeeds`

#### 方法說明

把參數 `feedIDs` 指定的每一款飼料的 `endDate` 設成參數 `endDate`。

```dart
Future<void> endFeeds(List<int> feedIDs, {required DateTime endDate})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `feedIDs` | `List<int>` | 要結束的飼料 |
| `endDate` | `DateTime` | 必填。結束日，只存日期部分 |

#### 輸出參數

`Future<void>`，完成時沒有回傳值。

#### 處理流程

1. 開啟 transaction
2. 參數 `feedIDs` 的每一款，依序以 `FeedEntity.update(feedID, endDate: endDate)` 設定結束日
3. 結束 transaction
