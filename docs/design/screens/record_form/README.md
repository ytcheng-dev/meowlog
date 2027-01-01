# 紀錄表單（`record_form`）

> 專案名稱：喵誌（MeowLog）
> 類別：`RecordFormScreen`（`screens/record_form_screen.dart`）
> 最後修訂：2026/12/28（M4-4）
> 說明：新增一筆紀錄的全頁表單，依紀錄類型（`RecordType`）顯示不同的欄位。M4 提供症狀與體重，排泄、飲水、就醫在 M7 加入。元件樣式見「元件規格」（docs/design/元件規格.md）。間距、字級與色彩角色的數值見「視覺規格」（docs/design/視覺規格.md）。
> 相關畫面：貓咪個人頁（`cat_profile`，docs/design/screens/cat_profile/README.md）
> 使用的 api：`CatApi`（docs/design/api/cat.md）的 `view`、`SymptomRecordApi`（docs/design/api/symptom_record.md）的 `create`、`WeightRecordApi`（docs/design/api/weight_record.md）的 `create`
> 使用的元件：`SymptomFormFields`、`WeightFormFields`、`DateDialog`、`CatAvatar`、`LoadErrorView`（docs/design/元件規格.md 的元件對照表）

---

## 1. 用途

在貓咪個人頁（`cat_profile`）按「＋」選好紀錄類型後，開啟這個畫面，為這隻貓新增一筆紀錄。對應「產品定位與功能盤點」（docs/design/產品定位與功能盤點.md）的 F07 症狀紀錄、F12 體重紀錄。

**顯示的內容**
- 標題列：「症狀紀錄」或「體重紀錄」
- 貓的頭像與名字（唯讀），以及日期
- 這個紀錄類型專屬的欄位

**使用者可以做的事**
- 選擇日期，預設是今天，可以補記
- 填寫專屬的欄位
- 按 `check` 儲存

**這個畫面不做的事**
- 只新增紀錄，不查看、編輯與刪除已存的紀錄。這三件事在 M5 的時間軸提供，規格在 M5 決定

**兩種紀錄類型**
- 症狀紀錄：選擇類型（嘔吐、其他），備註選填
- 體重紀錄：輸入重量，單位是公斤

## 2. 進入與離開

| 動作 | 結果 |
|---|---|
| 貓咪個人頁（`cat_profile`）的快速記錄選單（`QuickRecordSheet`）點紀錄類型 | 進入這個畫面，是該紀錄類型的表單 |
| 返回 | 放棄輸入，回到貓咪個人頁 |
| 儲存成功 | 回到貓咪個人頁，畫面底部顯示 SnackBar「已儲存」 |

返回指標題列的返回箭頭與 Android 系統的返回鍵（或返回手勢），兩者行為相同。放棄輸入時不跳確認。

「已儲存」由這個畫面顯示後再離開，不回傳結果，開啟表單的畫面不用另外處理。

**建構子**
- `RecordFormScreen(catID: <catID>, recordType: RecordType.symptom)`：症狀紀錄
- `RecordFormScreen(catID: <catID>, recordType: RecordType.weight)`：體重紀錄
- 參數 `recordType` 決定標題、專屬的欄位、儲存前的檢查與儲存的內容
- `RecordType`（`constants/record_type.dart`）的值是 `RecordType.symptom`、`RecordType.weight`，M7 再加入其他

## 3. 版面配置

**標題列**
- 左側：`arrow_back` 與標題，症狀為「症狀紀錄」，體重為「體重紀錄」
- 右側：`check`，tooltip「儲存」，圖示用 `primary`
- 沒有底部導覽列，因為 push 的子畫面會蓋住底部導覽列

**內容**
- 畫面左右與上方邊距 lg（16dp），下方 xxl（32dp）
- 內容可以上下捲動，鍵盤跳出時，輸入中的欄位要捲到看得到的位置
- 欄位之間 md（12dp）。例外：貓那一列和日期欄位之間 lg（16dp）
- 由上到下是共用的欄位，再接這個紀錄類型專屬的欄位

**共用的欄位**

| 欄位 | 內容 |
|---|---|
| 貓 | 一列，左邊是頭像（「元件規格」的「頭像」，直徑 72dp），間隔 md（12dp）是貓名（`titleMedium`、`onSurface`），垂直置中。沒有標籤與外框。貓名太長時換行。不能在表單裡更換，要換貓就回到那隻貓的個人頁 |
| 日期 | 標籤「日期 *」，必填。樣式同「元件規格」的「日期欄位」，格式 `yyyy/MM/dd`。預設是今天，可選的範圍從 1900/01/01 到今天，不能選未來的日期，不能清除 |

**症狀紀錄專屬的欄位**

欄位的內容見「元件規格」的「症狀欄位」（`SymptomFormFields`）。

**體重紀錄專屬的欄位**

欄位的內容見「元件規格」的「體重欄位」（`WeightFormFields`）。

## 4. 狀態

| 狀態 | 差異 |
|---|---|
| 症狀紀錄（參數 `recordType` 是 `RecordType.symptom`） | 標題「症狀紀錄」，專屬的欄位是類型與備註 |
| 體重紀錄（參數 `recordType` 是 `RecordType.weight`） | 標題「體重紀錄」，專屬的欄位是重量 |
| 讀取中 | 正在讀取貓的資料，外觀見「介面設計規範」（docs/design/介面設計規範.md）3.4。`check` 隱藏 |
| 讀取失敗 | 讀不到貓的資料，內容區顯示 `LoadErrorView`，按重試後重新讀取。`check` 隱藏 |
| 儲存中 | `check` 暫時不能按，避免重複送出。輸入框不鎖。此時按返回照常離開，紀錄仍會存入，但不顯示「已儲存」 |

## 5. 互動與邏輯

**儲存（`check`）**
- 先檢查，沒有通過就不呼叫 api，以 SnackBar 提示
- 症狀紀錄：沒有選類型，SnackBar「請選擇類型」
- 體重紀錄：重量沒填、不是數字、不大於 0 或超過 30 公斤，SnackBar「請輸入大於 0、不超過 30 公斤的重量」，游標移到重量欄位
- 重量的上限只是擋住輸入錯誤，例如漏打小數點，不是醫療合理範圍的判斷
- 重量換算：輸入的公斤乘 1000，再四捨五入成整數公克，存入 `weightRecords.weightInGrams`。輸入已限制最多兩位小數，所以結果是 10 的倍數
- 儲存成功：收起鍵盤，回到貓咪個人頁，SnackBar「已儲存」
- 儲存失敗：不分錯誤碼，一律 SnackBar「儲存失敗，請重試」，保留輸入內容，留在表單
- 儲存前的檢查通過時，正常操作下 `create` 只可能拋出 `CommonErrorCode.internal`

**日期欄位**
- 點欄位開啟日期對話框（「取消」「確定」），規則見「元件規格」的「日期欄位」與「日期對話框」
- 沒有「清除」，因為日期必填
- 「今天」以手機的時區為準

## 6. 截圖

| 檔案 | 畫面 |
|---|---|
| `record_form_symptom_light.png`、`record_form_symptom_dark.png` | 症狀紀錄 |
| `record_form_weight_light.png`、`record_form_weight_dark.png` | 體重紀錄 |

## 7. 截圖與規格的已知差異

- 左右邊距約 30dp，規格為 lg（16dp）
- 截圖沒有上方示意的狀態列
- 日期與重量的數字是襯線字型，因為匯出時字型沒有套用。實作使用系統預設字型
- 頭像剪影的差異和貓咪個人頁（`cat_profile`，docs/design/screens/cat_profile/README.md）的已知差異相同
