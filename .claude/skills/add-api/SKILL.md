---
name: add-api
description: 依已定案的 api 文件，為一個資源新增 api，包含錯誤碼、api 與 provider、helper 與測試
arguments: [resource]
disable-model-invocation: true
---

依照下列步驟為資源 `$resource` 新增 api。每一步都遵守 CLAUDE.md 的硬性規則：檔案異動前先詢問、一次處理一份檔案；執行指令前先詢問。使用者沒有明確說「定案」「確定」「可以」，就不算定案。

## 前提與範圍
- 開始前先確認 `app/lib/api/` 還沒有 `$resource` 的 api；已經有的話，停下來詢問使用者要做什麼，不要覆蓋
- 開始前先確認 `$resource` 的 api 文件已經存在：`docs/design/api/<資源的 snake_case>.md`（例如 `cat.md`、`feed_acceptance.md`）。不存在的話，停下來告訴使用者，不要自行撰寫
- api 文件「設計」列出的依賴（entity、trans）必須已經存在；還沒有的話，停下來告訴使用者
- 實作以 api 文件為準。文件寫得不清楚，或和其他文件、entity 互相矛盾時，停下來列出來告訴使用者，不要自行解讀，也不要修改 docs/ 底下的文件
- 不修改 entity、trans 與資料表（`app/lib/entity/`、`app/lib/db/`）；發現需要調整時，列出來告訴使用者

## 1. 讀取規格與範本
- `$resource` 的 api 文件：實作的依據
- 「docs/design/entity與api規範.md」，以及 `.claude/rules/api.md`、`.claude/rules/api-tests.md`
- 依賴的 entity 文件（`docs/design/entity/<表>.md`）、trans 文件（`docs/design/entity/trans/<功能>.md`）與「docs/design/models.md」
- `app/lib/api/errors/api_error_code.dart`：現有的錯誤碼
- 範本：`docs/design/api/cat.md`、`app/lib/api/cat_api.dart`、`app/test/api/cat_api_test.dart`

## 2. 建立檔案（一次一份，每份都先詢問）
依序處理：
1. `app/lib/api/errors/api_error_code.dart`：加上這個資源的錯誤碼 enum，名稱與 `message` 依 api 文件的錯誤碼總表
2. api（`app/lib/api/<資源的 snake_case>_api.dart`）：依 api 文件實作
3. `app/lib/providers/api_providers.dart`：加上這個 api 的 provider

## 3. 撰寫測試（一次一份，每份都先詢問）
- helper：`app/test/helper/<資源>_helper.dart`；已經存在就補上需要的成員，不存在就依 `cat_helper.dart` 的結構新增
- 測試：`app/test/api/<api 檔名>_test.dart`，涵蓋 `.claude/rules/api-tests.md` 的「必測項目」

## 4. 執行測試
先直接執行這次新增的測試檔 `flutter test test/api/<api 檔名>_test.dart`（在 `app/` 目錄）並回報結果。全部通過後，再執行 `flutter test test/api`。因為剛新增的部分最可能出錯，先確認它，再擴大範圍。失敗時說明原因並提出修正，取得同意後再改，直到全部通過。

## 5. 收尾
- 依 `.claude/rules/break-verification.md` 列出破壞驗證的做法，交給使用者自己執行
- 列出討論中延後或尚未決定的事項，詢問使用者是否要記到「docs/milestone/待辦事項.md」