# 畫面設計

> 專案名稱：喵誌（MeowLog）
> 說明：各畫面的設計文件與 Stitch 產生的參考截圖。每個畫面一個資料夾，放畫面文件（README.md）與截圖。規格以設計文件為準（「元件規格」docs/design/元件規格.md、「視覺規格」docs/design/視覺規格.md、「介面設計規範」docs/design/介面設計規範.md 與各畫面文件）；截圖與規格不一致時，以規格為準。

---

## 畫面對照表

畫面清單（「資訊架構與流程概括」）的名稱、識別名稱、程式碼的類別名稱與畫面文件的對應。新增畫面時，在設計階段加入一列。

| 畫面 | 識別名稱 | 類別 | 畫面文件 |
|---|---|---|---|
| 外框（底部導覽列與分頁切換） | `main` | `MainScreen` | [main/README.md](main/README.md) |
| 貓咪總覽（含已封存的貓） | `cat_overview` | `CatOverviewScreen` | [cat_overview/README.md](cat_overview/README.md) |
| 貓咪個人頁 | `cat_profile` | `CatProfileScreen` | [cat_profile/README.md](cat_profile/README.md) |
| 紀錄表單（症狀、體重） | `record_form` | `RecordFormScreen` | [record_form/README.md](record_form/README.md) |
| 飼料列表（含囤糧、歷史紀錄） | `feed_list` | `FeedListScreen` | [feed_list/README.md](feed_list/README.md) |
| 飼料詳細頁 | `feed_detail` | `FeedDetailScreen` | [feed_detail/README.md](feed_detail/README.md) |
| 設定首頁 | `settings` | `SettingsScreen` | [settings/README.md](settings/README.md) |
| 帳號與同步 | `account_sync` | `AccountSyncScreen` | [account_sync/README.md](account_sync/README.md) |

## 資料夾與檔名

- 每個畫面一個資料夾，資料夾名稱用識別名稱（英文；「開發規範」第 5 段：圖片路徑用英文）
- 資料夾內放畫面文件 `README.md` 與截圖
- 截圖檔名：`<識別名稱>_<light|dark>.png`；同一個畫面有不同狀態時，在識別名稱後加上狀態，例如 `cat_profile_edit_light.png`。外框沿用 M0-1 的 `tab_<分頁>_<light|dark>.png`
- 只保存截圖；Stitch 匯出的 `code.html`（網頁程式碼，色值與規格有微小偏移）與 `DESIGN.md`（與「視覺規格」重疊，且含與規則衝突的建議）不保存
- 截圖優先用匯出的 `screen.png`；匯出的截圖有問題（例如文字斷行、缺少實心圖示）時，改用 Stitch 畫布的螢幕截圖，並在畫面文件的已知差異註明

## 畫面文件的寫法

每份畫面文件依序包含以下段落；沒有內容的段落可以省略（例如外框沒有「互動與邏輯」）：

1. **開頭**：類別（含檔案路徑）、狀態、說明、相關畫面（只列導覽上直接相連的畫面，附文件路徑）
2. **用途**：只讀這一段，就能知道畫面顯示什麼、使用者能做什麼、有哪幾種樣子
3. **進入與離開**：從哪裡進來、每個離開的動作會到哪裡
4. **版面配置**：標題列的文字與按鈕、內容的排列；元件樣式引用「元件規格」，不重複寫
5. **狀態**：空狀態、各種模式的差異
6. **互動與邏輯**：每個操作的結果，以及失敗時的處理
7. **截圖**：檔案與對應的畫面
8. **截圖與規格的已知差異**

文字的寫法（功能編號、畫面名稱、尺寸單位、圖示名稱）見「協作規則」（docs/claude/協作規則.md）的「文件的寫法」。
