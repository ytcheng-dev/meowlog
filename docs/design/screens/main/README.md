# 外框（`main`）

> 專案名稱：喵誌（MeowLog）
> 類別：`MainScreen`（`screens/main_screen.dart`）
> 最後修訂：2026/12/19（M4-1）
> 說明：底部導覽列與分頁切換。元件樣式見「元件規格」（docs/design/元件規格.md）；數值見「視覺規格」（docs/design/視覺規格.md）。
> 相關畫面：貓咪總覽（`cat_overview`，docs/design/screens/cat_overview/README.md）

---

## 1. 用途

- `MainScreen` 只負責底部導覽列與分頁切換，用 `IndexedStack` 保留各分頁的狀態
- 各分頁首頁各自擁有 `Scaffold`，自己管理標題列與浮動按鈕

## 2. 版面配置

**頂部標題列**
- 樣式見「元件規格」的「標題列」（Material 3 預設）
- 分頁首頁的標題文字和導覽列的分頁名稱相同：貓咪、飼料、設定；右側按鈕見各分頁首頁的畫面文件

**底部導覽列**（`NavigationBar`）
- 高度 80dp（Material 3 預設）；3 個分頁永遠同時顯示圖示與標籤，標籤套用 `labelMedium`
- 選中：`secondaryContainer` 膠囊指示底＋實心圖示；未選中：線條圖示
- 從分頁 push 的子畫面會蓋住底部導覽列（App 只有一個 `Navigator`；見「介面設計規範」已確認的設計決策第 5 條）

各分頁的圖示見「視覺規格」第 8 段「固定使用的圖示」。

**內容區**
- 由各分頁首頁決定，見各畫面文件

## 3. 截圖

| 檔案 | 畫面 |
|---|---|
| `tab_cats_light.png`、`tab_cats_dark.png` | 貓咪分頁 |
| `tab_feeds_light.png`、`tab_feeds_dark.png` | 飼料分頁 |
| `tab_settings_light.png`、`tab_settings_dark.png` | 設定分頁 |

截圖是 M0-1 的分頁外框，內容區還是空殼；貓咪分頁的內容見貓咪總覽（`cat_overview`）。

## 4. 截圖與規格的已知差異

- 圖示來自 Material Symbols，造型不一定與 Flutter 內建的 `Icons` 相同
- 深色截圖的 `primary`、`primaryContainer`、`tertiary` 比 Flutter 實作淺（Stitch 的深色模式會另取 seed 重新推算）；分頁外框沒有用到這些角色
- 截圖上方的狀態列（時間、訊號、電量）是 Stitch 加的示意，不屬於 App 畫面
- 貓咪分頁截圖的標題列右側沒有 `more_vert`（M1-1 才加入），以貓咪總覽（`cat_overview`）為準
