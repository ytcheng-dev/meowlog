---
paths:
  - "app/test/db/converters/**"
---

# drift 型別轉換器測試慣例

## 檔案
- `app/test/db/converters/<轉換器檔名>_test.dart`，對應 `app/lib/db/converters/` 的檔案
- 新增測試檔前，先讀同目錄現有的測試檔，維持相同結構

## 結構
- 不使用資料庫，直接建立轉換器物件測試
- 用 `group('db/converters/<檔名>', ...)` 包住，`toSql`、`fromSql` 各自再用一層 group
- 直接建立 `const converter = Xxx();`，呼叫 `toSql`／`fromSql` 驗證

## 寫法
- 測試的輸入直接用建構子建立（例如 `DateTime(2026, 1, 5)`），不要用 `DateTime.parse` 產生輸入

## 必測項目
- `toSql` 的輸出格式
- `fromSql` 的結果
- `fromSql(toSql(x))` 來回一致

## 不做的事
- 不要自行做破壞驗證，那由使用者自己做