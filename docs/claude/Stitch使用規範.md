# Stitch 使用規範

> 專案名稱：喵誌（MeowLog）
> 整理日期：2026/09/30（M0-1）
> 最後修訂：2026/10/24（M3-1b）
> 說明：使用 Google Stitch 產生畫面設計時的固定做法，給 Claude 撰寫 Stitch prompt 時參考。每個里程碑的設計流程見「開發里程碑總表」（docs/milestone/總表.md）的「設計流程」；設計規範見「介面設計規範」（docs/design/介面設計規範.md）。

---

## 1. Stitch 在流程中的定位

- Stitch 的畫面是用來**看整體感覺、找問題**的初稿，不是規格。色碼、字級、元件尺寸以寫進文件的規格為準，實作以 Flutter 的 `ThemeData` 為準。
- Stitch 畫出來的元件形狀不一定和 Flutter 元件相同（例如分段選擇），檢查時看配色、層級、資訊量等方向，不要求形狀一致。
- 不要用 Stitch 產生「規範表」「樣式表」這類畫面：資訊量大、看不出實際效果。一律產生**放了真實示範內容的實際畫面**來判斷。

## 2. prompt 的寫法

**語言與格式**
- 英文本文，並指定畫面上的文字使用繁體中文（台灣）
- 每份 prompt 都附上中文對照給使用者看
- prompt 放在 code block，方便複製

**內容原則**
- **一次只做一件事**：一個 prompt 只產生一張畫面，或只做一兩處修改。不要在同一個 prompt 裡同時改版面和改元件，也不要把「設定設計系統」和「產生畫面」放在一起。要求太複雜時，Stitch 容易整個版面重做、忘記之前的結果
- **不要太長**：超過約 5,000 字元時，Stitch 可能漏掉部分元件
- **用形容詞定調**：例如「calm, homey」，會影響整體配色與字型方向
- **用具體的 UI 術語**：寫「加大標題字級」、「卡片用 2 欄排列」，不要寫「讓它好看一點」
- **放真實內容**：用接近實際的文字（貓名、體重、日期），不用 Lorem ipsum 之類的佔位文字；但貓名、飼料品牌用代稱（貓 A、飼料 A）
- **畫面上的文字直接寫出中文原文**：卡片、清單這類有好幾行文字的元件，逐行列出要顯示的中文，英文只用來說明樣式與排列。不要用「Name」「Feed note」這類英文欄位標記代替，因為 Stitch 可能把標記畫到畫面上，對照規格時也看不出實際會出現哪些字
- **用色碼指定顏色**：只為畫面上用到的元件指定色碼，並在中文對照附上角色名稱，例如 `#D5E1ED`（`secondaryContainer`）。因為 Stitch 匯出的 `code.html` 會自己換掉角色的色值（例如把 `secondaryContainer` 畫成 `#d5e4f3`），只寫角色名稱時，畫面和實機的顏色會有落差。色碼取自第 3 段的色值對照表。疊上不透明度的顏色，要先算出疊在底色上的結果再寫進 prompt，因為 Stitch 不一定能正確處理透明度

**每份 prompt 固定帶入的限制**（來自介面設計規範 3.1、3.3）
- Android 手機 App 畫面（直式、寬 360dp）、Material Design 3；新專案要確認裝置類型是 App 而不是 Web，否則會產生桌面寬版畫面
- 不使用紅、橘、黃、綠（例外：刪除與系統錯誤訊息可用紅、橘，見「視覺規格」）；不使用驚嘆號
- 內文至少 16sp
- 選中的選項同時用底色和外框表示
- 寫明字級：Stitch 設計系統預設使用 Material 3 的字級（內文 14、標籤 12），與「視覺規格」不同
- 寫明不使用 tertiary 與 error：Stitch 的設計系統說明會建議用 tertiary 表示提醒或趨勢，違反色彩規則
- 圖示寫明 Material Symbols 名稱（例如 `rice_bowl`），不要只描述造型

## 3. 設計系統（Design System）

- Stitch 會為每個專案建立一份設計系統：Primary／Secondary／Tertiary／Neutral 四個顏色（各自自動推算出由深到淺的色調）、字型、元件樣式。原理和 Flutter 的 `ColorScheme.fromSeed` 相同。
- 設計系統只在同一個 Stitch 專案內有效，不能跨專案共用。
- 設定方式：找不到設定面板時，直接在 prompt 裡寫「set up this project's design system: ...」，由 Stitch 建立。這個 prompt 只做設定，不同時產生畫面。
- 設計系統可以匯出成 DESIGN.md（Google 開源的格式，包含色彩、字級、圓角、間距、元件等 token 與設計說明）。

**喵誌的設計系統設定**（M0-1 定案，色彩規則見「視覺規格」）
- 只指定 Primary `#6B8BA4`（seed color）與字型 Roboto；Secondary、Tertiary、Neutral 與深色模式的色值都交給 Stitch 推算，不另外指定
- 原因：亮色模式下，Stitch 的推算方式等同 Flutter 的 `DynamicSchemeVariant.fidelity`（M0-1 用演算法比對確認），只給 seed 時色值和實作一致；另外指定其他顏色，Stitch 會改用這些值推算，造成和實作不一致
- 深色模式的差異：Stitch 會另取一個淺色 seed（M0-1 為 `#A2C9E8`）重新推算，即使 prompt 寫明從 `#6B8BA4` 推算也一樣。因此深色畫面的 `primary`、`primaryContainer`、`tertiary` 會比 Flutter 實作淺；`surface`、`secondaryContainer` 與文字色則幾乎相同。M3-1b 起，深色畫面也用色值對照表的深色值指定，不使用 Stitch 的深色配色
- M0-1 已建立新的 Stitch 專案並套用此設定
- 亮色配色在 Stitch 裡的名稱是「Serene Companion」，深色是「Serene Companion Dark」。prompt 直接寫 using the "Serene Companion" color palette，深色版寫 using the "Serene Companion Dark" color palette
- Stitch 會把卡片畫成白色，但 Flutter 的 `Card` 預設底色是 `surfaceContainerLow`（亮色 `#F4F3F5`），比白色略灰。有卡片的畫面要在 prompt 指定卡片底色

**色值對照表**（寫 prompt 用）
- 以 seed `#6B8BA4` 與 fidelity，用 Material 色彩演算法（2021 規格，Python 套件 `materialyoucolor`）計算。亮色、深色各 6 個角色和「視覺規格」的參考色值相同，所以其他角色也和 Flutter 實際產生的值相同（M3-1b 確認）
- 這張表只用來寫 Stitch 的 prompt。實作一律使用 `ColorScheme` 的角色，不在程式碼寫色碼
- seed 或 `DynamicSchemeVariant` 改變時，要重新計算

| 角色 | 亮色 | 深色 |
|---|---|---|
| `surface` | `#FAF9FB` | `#121415` |
| `surfaceContainerLowest` | `#FFFFFF` | `#0D0E10` |
| `surfaceContainerLow` | `#F4F3F5` | `#1A1C1D` |
| `surfaceContainer` | `#EEEDEF` | `#1E2021` |
| `surfaceContainerHigh` | `#E8E8EA` | `#292A2C` |
| `surfaceContainerHighest` | `#E3E2E4` | `#333537` |
| `onSurface` | `#1A1C1D` | `#E3E2E4` |
| `onSurfaceVariant` | `#42474C` | `#C2C7CD` |
| `outline` | `#72787D` | `#8C9197` |
| `outlineVariant` | `#C2C7CD` | `#42474C` |
| `primary` | `#3F5F77` | `#AACBE6` |
| `onPrimary` | `#FFFFFF` | `#0F3349` |
| `primaryContainer` | `#587890` | `#7494AE` |
| `onPrimaryContainer` | `#FCFCFF` | `#002336` |
| `secondaryContainer` | `#D5E1ED` | `#3C4852` |
| `onSecondaryContainer` | `#58646E` | `#AAB7C2` |
| `error` | `#BA1A1A` | `#FFB4AB` |

## 4. 操作習慣

- 每一步結果滿意時就先截圖保存，避免之後 Stitch 意外重做畫面
- 亮色確定後，再產生深色版本；深色版優先從已確認的深色畫面複製後修改，沒有可以複製的深色畫面時，才從亮色畫面轉換
- 從亮色畫面轉換成深色時，Stitch 常會保留部分亮色的值，例如標題列的圖示、底部導覽列未選中的項目、圖示方塊，而且針對這些地方的修正不一定生效。轉換後要逐一核對，能從深色畫面複製就不要從亮色轉換
- 截圖的存放位置與命名見「畫面設計」（docs/design/screens/README.md）：每個畫面一個資料夾
- 新畫面要建立畫面資料夾與畫面文件，並在「畫面設計」的畫面對照表加入一列；截圖檔名使用表上的「識別名稱」
- 修改或延伸畫面時，優先「複製一張已經正確的畫面，再只改有差異的地方」，比用文字描述「和某張畫面一樣」可靠
- 匯出的壓縮檔（`screen.png`、`code.html`、`DESIGN.md`）可以交給 Claude 檢查：`code.html` 能讀到實際的字級、色值與圖示名稱
- 匯出的 `screen.png` 可能缺少實心圖示、文字斷行錯誤，或沒有套用不透明度（字型或樣式沒載入完就截圖），例如底部導覽列選中的 `rice_bowl`、停用欄位的變淡效果。遇到時改用螢幕截圖，截圖前先取消選取，避免截到選取框
- 生成次數有月額度（教學文章的資料：Standard 約 350 次、Experimental 約 50 次，可能已變動），不必要的重新生成要避免
- 匯入圖片：先把圖片匯入 Stitch，prompt 裡直接寫檔名（例如 `default_avatar_light.png`）。需要跟著主題變色的圖片（例如單色剪影），先在 Stitch 外合成亮色、深色兩版再匯入。Stitch 仍可能重新處理圖片（例如放大剪影），截圖只作參考，實作以規格為準
- 長畫面：Stitch 畫面的高度預設約 800，內容超過時，匯出的 `screen.png` 只有第一個螢幕。先在 Stitch 把畫面拉高到放得下全部內容，再匯出
- 畫布截圖可能截到畫面外的空白或其他元素，存檔前確認圖片只有手機畫面

## 5. 參考資料

- [Stitch Prompt Guide（Google AI Developers Forum）](https://discuss.ai.google.dev/t/stitch-prompt-guide/83844)
- [Google Stitch Complete Guide（NxCode）](https://www.nxcode.io/resources/news/google-stitch-complete-guide-vibe-design-2026)
- [Google Stitch — How to get the absolute best out of it?（Medium）](https://kunalxarora.medium.com/google-stitch-how-to-get-the-absolute-best-out-of-it-9671f26614ac)
- [Prompting For Interfaces: Write Better Specs For Google Stitch](https://aicompetence.org/prompting-for-interfaces-better-specs-for-stitch/)
- [google-labs-code/design.md（GitHub）](https://github.com/google-labs-code/design.md)
