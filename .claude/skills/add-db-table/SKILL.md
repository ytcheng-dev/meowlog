---
name: add-db-table
description: 依「資料結構初稿」新增一張 drift 資料表，包含 model、表定義、註冊到 AppDatabase 與 schema 測試
arguments: [table]
disable-model-invocation: true
---

依照下列步驟新增資料表 `$table`。每一步都遵守 CLAUDE.md 的硬性規則：檔案異動前先詢問、一次處理一份檔案；執行指令前先詢問。

## 1. 讀取規格與範本
- 讀「docs/design/資料結構初稿.md」中 `$table` 的段落，包括欄位表、限制、設計重點
- 讀現有的表檔案與 model 作為範本：`app/lib/db/cats.dart`、`app/lib/db/care_dimensions.dart`、`app/lib/db/care_dimension_options.dart`、`app/lib/db/converters/date_only_converter.dart`

## 2. 提出計畫，等使用者確認
用表格列出每個欄位：欄位名稱、drift 寫法、是否選填、加了哪些限制。
如果有任何欄位或限制屬於 `db-tables.md` 的「尚無慣例的情況」，或規格本身有不清楚的地方，列在計畫最後，並說明可能的做法。**不要自行決定，等使用者回答後才繼續。**

## 3. 建立檔案（一次一份，每份都先詢問）
依序處理：
1. enum（`app/lib/constants/`，如果需要）
2. model（`app/lib/models/`）
3. 表（`app/lib/db/`）
4. `app/lib/db/app_database.dart`：加上 import，並加入 `tables: [...]`

## 4. 產生程式碼
請使用者執行 `dart run build_runner build`（在 `app/` 目錄），或先詢問是否由你執行。完成後讀 `app_database.g.dart`，確認新表的 SQL 名稱、CHECK 與外鍵符合預期。

## 5. 撰寫測試
- 先讀 `app/test/db/cats_test.dart`，作為結構範本（同時會載入 `.claude/rules/db-table-tests.md`）
- 依 `.claude/rules/db-table-tests.md` 撰寫 `app/test/db/<表名 snake_case>_test.dart`，涵蓋其中「必測項目」的每一項

## 6. 執行測試
先直接執行這次新增的測試檔 `flutter test test/db/<表名 snake_case>_test.dart`（在 `app/` 目錄）並回報結果。全部通過後，再執行 `flutter test test/db`。

## 7. 收尾
- 依 `.claude/rules/break-verification.md` 列出破壞驗證的做法，交給使用者自己執行；這張表的每個限制都要有一項
  - 寫法與其他表完全相同、已經驗證過的限制，在「預期變紅的測試」欄註明「可略過」
- 不修改任何 docs/ 底下的文件；有需要同步的內容，列出來告訴使用者
- 不可以修改 `.g.dart` 等產生的檔案