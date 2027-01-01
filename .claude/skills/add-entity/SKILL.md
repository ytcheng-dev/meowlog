---
name: add-entity
description: 依已定案的 entity 文件，為一張資料表新增 entity，包含 entity 與 provider、helper 與測試
arguments: [table]
disable-model-invocation: true
---

依照下列步驟為資料表 `$table` 新增 entity。每一步都遵守 CLAUDE.md 的硬性規則：檔案異動前先詢問、一次處理一份檔案；執行指令前先詢問。使用者沒有明確說「定案」「確定」「可以」，就不算定案。

## 前提與範圍
- 開始前先確認 `app/lib/entity/` 還沒有 `$table` 的 entity；已經有的話，停下來詢問使用者要做什麼，不要覆蓋
- 開始前先確認 `$table` 的 entity 文件已經存在：`docs/design/entity/<資料表單數的 snake_case>.md`（例如 `cats` 的 `cat.md`、`feedAcceptances` 的 `feed_acceptance.md`）。不存在的話，停下來告訴使用者，不要自行撰寫
- 實作以 entity 文件為準。文件寫得不清楚，或和其他文件、資料表互相矛盾時，停下來列出來告訴使用者，不要自行解讀，也不要修改 docs/ 底下的文件
- 不修改資料表（`app/lib/db/`）；發現資料表需要調整時，列出來告訴使用者
- 不撰寫 api：api 用 `add-api` 另外處理

## 1. 讀取規格與範本
- `$table` 的 entity 文件：實作的依據
- 「docs/design/entity與api規範.md」，以及 `.claude/rules/entity.md`、`.claude/rules/entity-tests.md`
- 「docs/design/資料結構初稿.md」中 `$table` 的段落
- `app/lib/db/` 中 `$table` 的表檔案：欄位、型別、可否為 null、預設值、CHECK、外鍵
- `app/lib/models/` 中對應的 model
- 範本：`docs/design/entity/cat.md`、`app/lib/entity/cat_entity.dart`、`app/test/entity/cat_entity_test.dart`、`app/test/helper/cat_helper.dart`

## 2. 建立檔案（一次一份，每份都先詢問）
依序處理：
1. entity（`app/lib/entity/<表單數的 snake_case>_entity.dart`）：依 entity 文件實作
2. `app/lib/providers/entity_providers.dart`：加上這個 entity 的 provider

## 3. 撰寫測試（一次一份，每份都先詢問）
- helper：`app/test/helper/<資源>_helper.dart`；已經存在就補上需要的成員，不存在就依 `cat_helper.dart` 的結構新增
- 測試：`app/test/entity/<entity 檔名>_test.dart`，涵蓋「entity 與 api 規範」第 6 段「entity」的每一項

## 4. 執行測試
先直接執行這次新增的測試檔 `flutter test test/entity/<entity 檔名>_test.dart`（在 `app/` 目錄）並回報結果。全部通過後，再執行 `flutter test test/entity`。因為剛新增的部分最可能出錯，先確認它，再擴大範圍。失敗時說明原因並提出修正，取得同意後再改，直到全部通過。

## 5. 收尾
- 依 `.claude/rules/break-verification.md` 列出破壞驗證的做法，交給使用者自己執行
- 列出討論中延後或尚未決定的事項，詢問使用者是否要記到「docs/milestone/待辦事項.md」