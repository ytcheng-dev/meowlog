---
paths:
  - "app/lib/widgets/**"
  - "app/test/widgets/**"
---

# 元件慣例

樣式、介面原則與共用的測試慣例見 `.claude/rules/ui.md`。

## 檔案與命名
- 一個元件一個檔案：`app/lib/widgets/<檔案路徑>.dart`。同一類的元件放在子資料夾（目前只有 `record_form/`），檔案路徑依「docs/design/元件規格.md」元件對照表的檔案欄
- 類別名稱與檔名依「docs/design/元件規格.md」的元件對照表；表上沒有的元件，先停下來詢問使用者
- 樣式依元件對照表「樣式」欄指向的「元件規格」段落
- 測試：`app/test/widgets/<檔案路徑>_test.dart`，子資料夾與元件相同

## 職責
- 職責與畫面的分工以「docs/design/畫面實作規範.md」第 6 段為準
- 使用 `StatelessWidget`；需要保存自己的輸入狀態（例如輸入框的內容）時才用 `StatefulWidget`
- 不使用 `ConsumerWidget`、`ConsumerStatefulWidget`；不 import `flutter_riverpod`、`providers/`、`api/`、`entity/`、`db/`；資料型別可以 import `models/`
- 不自行導覽（`Navigator`）、不顯示 SnackBar 或確認對話框；例外：為了取得輸入值而開的選擇器（例如 `DateDialog`）由 widget 自己開啟

## 測試
- 待測元件包在 `MaterialApp(theme: lightTheme, home: Scaffold(body: ...))` 裡，不需要 `ProviderScope`
- callback 以測試裡的變數記錄是否被呼叫、收到哪些參數
- 涵蓋傳入資料的各種情況（例如欄位沒有值時顯示「—」），以及每一個 callback