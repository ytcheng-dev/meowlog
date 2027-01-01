# 飼料列表（`feed_list`）

> 專案名稱：喵誌（MeowLog）
> 類別：`FeedListScreen`（`screens/feed_list_screen.dart`）
> 最後修訂：2026/10/25（M3-3a）
> 說明：飼料分頁的首頁，列出正在食用的飼料；同一個畫面也用來列出囤糧與歷史紀錄。元件樣式見「元件規格」（docs/design/元件規格.md）；外框見「外框」（docs/design/screens/main/README.md）。
> 相關畫面：飼料詳細頁（`feed_detail`，docs/design/screens/feed_detail/README.md）、外框（`main`，docs/design/screens/main/README.md）
> 使用的 api：`FeedApi`（docs/design/api/feed.md）的 `watchList`。`FeedAcceptanceApi`（docs/design/api/feed_acceptance.md）的 `watchList`。`CatApi`（docs/design/api/cat.md）的 `watchList`
> 使用的元件：`FeedSummaryCard`、`LoadErrorView`（docs/design/元件規格.md 的元件對照表）

---

## 1. 用途

以卡片列出飼料，查看每款飼料的食用起訖時間與各貓的接受度。對應「產品定位與功能盤點」（docs/design/產品定位與功能盤點.md）的 F03 換糧紀錄、F04 接受度。

**三種列表**

| 列表 | 列出的飼料 | 進入方式 |
|---|---|---|
| 正在食用（飼料分頁首頁） | 有開始日，沒有結束日 | 底部導覽列的「飼料」 |
| 囤糧 | 沒有開始日 | 首頁的 `more_vert` 選單 |
| 歷史紀錄 | 有開始日，也有結束日 | 首頁的 `more_vert` 選單 |

- 三種列表是同一個畫面，以建構子參數切換，卡片的樣式相同

**使用者可以做的事**
- 點卡片進入飼料詳細頁，在那裡查看、編輯、刪除與評分接受度
- 新增飼料：首頁與囤糧的標題列 `add`
- 從首頁的 `more_vert` 選單進入囤糧、歷史紀錄

## 2. 進入與離開

| 動作 | 結果 |
|---|---|
| 底部導覽列點「飼料」 | 進入首頁 |
| 首頁的 `more_vert` 選單點「囤糧」，或首頁的「查看囤糧」按鈕 | push 囤糧 |
| 首頁的 `more_vert` 選單點「歷史紀錄」 | push 歷史紀錄 |
| 首頁或囤糧的 `add` | push 飼料詳細頁（`feed_detail`），新增模式 |
| 點卡片 | push 飼料詳細頁，檢視模式 |
| 囤糧、歷史紀錄按返回 | 回到首頁 |

**建構子**
- `FeedListScreen()`：首頁（`status` 預設為 `FeedStatus.current`）
- `FeedListScreen(status: FeedStatus.stock)`：囤糧
- `FeedListScreen(status: FeedStatus.history)`：歷史紀錄
- `FeedStatus`（`constants/feed_status.dart`）的值：`stock`（囤糧）、`current`（正在食用）、`history`（歷史）

## 3. 版面配置

**標題列**

| | 首頁 | 囤糧 | 歷史紀錄 |
|---|---|---|---|
| 左側 | 「飼料」 | `arrow_back` 與「囤糧」 | `arrow_back` 與「歷史紀錄」 |
| 右側 | `add`（tooltip「新增飼料」）、`more_vert` | `add`（tooltip「新增飼料」） | 無 |

- 首頁有底部導覽列。囤糧、歷史紀錄是 push 的子畫面，會蓋住底部導覽列

**`more_vert` 選單**
- `PopupMenuButton`，tooltip「更多選項」
- 項目：「囤糧」「歷史紀錄」，一般文字色
- 讀取中、讀取失敗時也照常顯示，因為選單項目不依賴資料

**內容**（畫面左右與上方邊距 lg（16dp），下方 xxl（32dp））
- 每款飼料一張飼料卡片，一欄垂直排列，卡片之間 md（12dp）
- 卡片的內容見「元件規格」的「飼料卡片」
- 排序：
  - 首頁、歷史紀錄：開始日由新到舊，同一天時 `feedID` 大的在上面
  - 囤糧：`feedID` 由大到小，也就是後登錄的在上面。因為 `feeds` 沒有建立時間的欄位

## 4. 狀態

**沒有資料時**（文字顯示在內容區正中央，`bodyLarge`、`onSurfaceVariant`，見「介面設計規範」3.4）

| 列表 | 情況 | 顯示 |
|---|---|---|
| 首頁 | 沒有正在食用，但有囤糧 | 「目前沒有正在食用的飼料」，下方間隔 md（12dp）一顆次要按鈕「查看囤糧」（`OutlinedButton`） |
| 首頁 | 沒有正在食用、也沒有囤糧，但有歷史 | 「目前沒有正在食用的飼料」 |
| 首頁 | 完全沒有飼料 | 「目前沒有任何飼料，點右上角的 `add` 新增」 |
| 囤糧 | 沒有囤糧 | 「目前沒有囤糧，點右上角的 `add` 新增」 |
| 歷史紀錄 | 沒有歷史 | 「目前沒有歷史紀錄」 |

- 文字裡的 `add` 以行內圖示顯示：20dp、和文字同色、和文字垂直置中，前後不加空格
- 首頁的空狀態要知道有沒有囤糧與歷史，另外以 `FeedApi.watchList()` 監看囤糧與歷史

**讀取中與讀取失敗**：照「介面設計規範」3.4。

## 5. 互動與邏輯

- 列表監看資料，從飼料詳細頁返回時，會反映新增、修改、刪除與評分的結果
- 在飼料詳細頁改了日期，飼料的分類可能改變，回到列表時那一筆會出現在其他列表。例如在囤糧點一包、填上開始日，回到囤糧時它已經不在，而是出現在首頁。這是預期的結果，不另外提示

## 6. 截圖

| 檔案 | 畫面 |
|---|---|
| `feed_list_light.png`、`feed_list_dark.png` | 首頁，有正在食用的飼料 |
| `feed_list_no_current_light.png`、`feed_list_no_current_dark.png` | 首頁，沒有正在食用，但有囤糧 |
| `feed_list_empty_light.png`、`feed_list_empty_dark.png` | 首頁，完全沒有飼料 |
| `feed_list_stock_light.png`、`feed_list_stock_dark.png` | 囤糧 |
| `feed_list_history_light.png`、`feed_list_history_dark.png` | 歷史紀錄 |

- 示範內容的貓名與飼料用代稱。「貓 E 長名字」用來呈現貓名的截斷

## 7. 截圖與規格的已知差異

- 接受度區域上段的上方內距：截圖約 14dp，規格為 md（12dp）
- 深色截圖的膠囊文字因為截圖縮放而糊掉，看起來像粗體；規格是 `bodyLarge`（字重 400）
- 截圖的尺寸不一致，因為有的是 Stitch 匯出的 `screen.png`，有的是畫布的螢幕截圖；只影響比例，不影響內容
- 截圖上方的狀態列是 Stitch 加的示意
