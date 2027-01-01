# 貓咪總覽（`cat_overview`）

> 專案名稱：喵誌（MeowLog）
> 類別：`CatOverviewScreen`（`screens/cat_overview_screen.dart`）
> 狀態：已定案（2026/10/06，M1-1）；卡片內容於 M5 擴充
> 說明：貓咪分頁的首頁，同一個畫面也用來列出已封存的貓。元件樣式見「元件規格」（docs/design/元件規格.md）；外框見「外框」（docs/design/screens/main/README.md）。
> 相關畫面：貓咪個人頁（`cat_profile`，docs/design/screens/cat_profile/README.md）、外框（`main`，docs/design/screens/main/README.md）
> 使用的 api：`CatApi`（docs/design/api/cat.md）的 `watchList`
> 使用的元件：`CatSummaryCard`、`AddCatCard`、`AddCatButton`、`LoadErrorView`（docs/design/元件規格.md 的元件對照表）

---

## 1. 用途

貓咪分頁的首頁，讓飼主一眼看到自己有哪些貓，並從這裡進入每隻貓的貓咪個人頁（`cat_profile`）。對應「產品定位與功能盤點」（docs/design/產品定位與功能盤點.md）的 F01 貓咪檔案、F02 貓咪總覽與個別查看。

**顯示的內容**
- 每隻未封存的貓一張卡片，2 欄排列，卡片上有頭像與名字（M5 起會加入最近體重等重點狀態）
- 卡片的最後固定有一張「新增貓咪」卡片
- 還沒有貓，或所有貓都已封存時，畫面正中央只有一顆「新增貓咪」按鈕

**使用者可以做的事**
- 點卡片：進入這隻貓的個人頁，查看、編輯、封存或刪除
- 新增貓咪：從最後的新增卡片，或空狀態的按鈕
- 查看已封存的貓：從標題列的 `more_vert` 選單進入

**已封存的貓**
- 已封存的貓不會出現在總覽，而是另外 push 一頁「已封存的貓」來列出
- 這一頁和總覽是同一個畫面（同一個類別，以建構子參數 `isArchived` 切換，見第 2 段），卡片的樣式與排列相同，差別是：
  - 標題列是 `arrow_back`＋「已封存的貓」，沒有 `more_vert` 選單，也沒有底部導覽列
  - 每張卡片右上角有收納箱圖示，表示已封存
  - 沒有已封存的貓時，顯示「沒有已封存的貓」
  - 沒有新增卡片
- 點卡片一樣進入個人頁，可以在那裡取消封存或刪除

## 2. 進入與離開

| 動作 | 結果 |
|---|---|
| 底部導覽列「貓咪」 | 進入總覽 |
| `more_vert` 選單 →「已封存的貓」 | push 已封存的貓（同一個畫面） |
| 點卡片 | push 貓咪個人頁（`cat_profile`），檢視模式 |
| 新增卡片，或空狀態的按鈕 | push 貓咪個人頁（`cat_profile`），新增模式 |
| 已封存的貓：返回 | 回到總覽 |

**建構子**
- `CatOverviewScreen()`：總覽（`isArchived` 預設為 `false`）
- `CatOverviewScreen(isArchived: true)`：已封存的貓
- `isArchived` 直接作為 `watchList(isArchived:)` 的參數

## 3. 版面配置

| | 總覽 | 已封存的貓 |
|---|---|---|
| 標題列 | 「貓咪」＋右側 `more_vert` | `arrow_back`＋「已封存的貓」，右側沒有按鈕 |
| 底部導覽列 | 有 | 沒有（push 上來的子畫面） |
| 內容 | 貓咪卡片，2 欄；最後一張是新增卡片 | 貓咪卡片，2 欄；卡片右上角加 `inventory_2`；沒有新增卡片 |

- 貓咪卡片與新增卡片的樣式見「元件規格」的「貓咪卡片」與「新增卡片」
- 排列順序：依新增的順序（`catID` 由小到大）
- `more_vert` 選單（`PopupMenuButton`）：只有「已封存的貓」一項，一般文字色；tooltip「更多選項」；讀取中、讀取失敗時也照常顯示（選單不需要貓的資料，讀取失敗時也能進入已封存的貓）
- 卡片區的邊距：左右與上方 lg（16dp），下方 xxl（32dp）

## 4. 狀態

**有貓**：顯示貓咪卡片。

**空狀態（總覽）**：沒有未封存的貓，包括所有貓都已封存。
- 內容區正中央一顆圓形按鈕：直徑 80dp、`primary` 底色、無陰影
- 圖示：`pets`（圖示 40dp、`onPrimary`），右下角疊一個徽章（直徑 20dp 的 `onPrimary` 圓形，內含圖示 14dp 的 `add`，`primary` 色）；徽章位置與各部位的比例見「元件規格」的「新增卡片」（`AddCatIcon`）
- 沒有說明文字；tooltip 與無障礙標籤「新增貓咪」
- `more_vert` 選單照常顯示，全部封存時仍能從「已封存的貓」找回

**空狀態（已封存的貓）**：內容區正中央顯示「沒有已封存的貓」，`bodyLarge`、`onSurfaceVariant`，沒有按鈕。

## 5. 互動與邏輯

- 從貓咪個人頁（`cat_profile`）返回時，列表要反映個人頁的變更：新增、改名、封存、取消封存、刪除
- 封存的貓從總覽消失，出現在已封存的貓；取消封存則相反
- 錯誤提示依「介面設計規範」3.4，一律用 SnackBar

## 6. 截圖

| 檔案 | 畫面 |
|---|---|
| `cat_overview_empty_light.png`、`cat_overview_empty_dark.png` | 空狀態 |
| `cat_overview_light.png`、`cat_overview_dark.png` | 有貓 |
| `cat_overview_archived_light.png`、`cat_overview_archived_dark.png` | 已封存的貓 |

已封存的貓的空狀態沒有截圖，以本文件為準。

## 7. 截圖與規格的已知差異

- 頭像：Stitch 重新處理了匯入的圖片，剪影較大、肩膀較寬；以「元件規格」的「頭像」為準
- 空狀態按鈕：徽章帶淡陰影、徽章內的 `add` 用 seed 色 `#6B8BA4`；實作不加陰影，`add` 用 `primary`
- 深色空狀態按鈕：Stitch 用 `primaryContainer`／`onPrimaryContainer`；實作用 `primary`／`onPrimary`（深色下兩者色值接近）
- 亮色 `primary` 的色值為 `#3A627C`，規格為 `#3F5F77`（Stitch 的微小偏移）
- 截圖上方的狀態列是 Stitch 加的示意
- `cat_overview_light.png`、`cat_overview_dark.png` 是 Stitch 畫布的螢幕截圖（匯出的 `screen.png` 有文字斷行的問題），尺寸比其他截圖小
