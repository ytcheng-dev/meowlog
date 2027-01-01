---
name: sync-care-dimension-seeds
description: 依設計文件補齊或更新內建面向與預設選項（careDimensionSeeds）與 CareDimensionCode 的常數，並更新對應的測試
disable-model-invocation: true
---

依照下列步驟處理。每一步都遵守 CLAUDE.md 的硬性規則：檔案異動前先詢問、一次處理一份檔案；執行指令前先詢問。

## 1. 讀取規格與現況
- 讀「docs/design/資料結構初稿.md」的 `careDimensions` 段落；其中的「內建資料」表是面向與預設選項的唯一出處
- 讀「docs/design/api/care_dimension.md」的「用詞」：`CareDimensionCode` 常數名稱的出處
- 讀「docs/design/資訊架構與流程概括.md」的內建面向清單，只用來檢查是否與「內建資料」表一致
- 讀 `app/lib/db/seeds/care_dimension_seeds.dart`、`app/lib/constants/care_dimension_code.dart`、`app/lib/db/app_database.dart`、`app/test/db/seeds/care_dimension_seeds_test.dart`（同時會載入 `.claude/rules/db-seeds.md`）

## 2. 提出計畫，等使用者確認
用表格列出文件中的每個面向：category、code、`CareDimensionCode` 的常數名稱、label、選項（依順序），並標示它在資料檔中的狀態：已存在且一致／需新增／內容不同。
以下情況列在計畫最後，**不要自行決定，等使用者回答後才繼續**：
- 文件之間、或文件與資料檔之間互相矛盾
- 文件把選項標示為暫定
- 「用詞」的常數表沒有這個面向的常數名稱
- 需要刪除資料檔中已存在的面向
- 需要修改 `app_database.dart` 的寫入邏輯

## 3. 修改常數與資料檔
- 依計畫修改 `app/lib/constants/care_dimension_code.dart`：每個面向一個常數，名稱依「用詞」的常數表，值為「內建資料」表的 code
- 依計畫修改 `app/lib/db/seeds/care_dimension_seeds.dart`：`code` 一律使用 `CareDimensionCode` 的常數，不直接寫字串；面向的排列順序依照「資料結構初稿」「內建資料」表的順序

## 4. 更新測試
依 `.claude/rules/db-seeds.md` 的「測試（A＋B）」修改 `app/test/db/seeds/care_dimension_seeds_test.dart`，涵蓋資料檔中的每個面向：
- B（驗證資料檔內容）：在測試中直接寫出定案內容（字面值），與資料檔比對；不可拿資料檔本身當預期值，`code` 也不可使用 `CareDimensionCode` 的常數。用能唯一識別一筆資料的欄位找到對應的項目，並確認恰好一筆；不依賴資料檔的排列順序
- A：用 `category` + `code` 查詢面向（`row.code.equals(code) & row.category.equalsValue(category)`）；選項依 `sortOrder` 排序後，逐筆比對 `optText` 與 `sortOrder`

## 5. 執行測試
- 先直接執行 `flutter test test/db/seeds/care_dimension_seeds_test.dart`（在 `app/` 目錄）並回報結果。全部通過後，再執行 `flutter test test/db`。
- 資料檔與常數不是表定義，不需要執行 `build_runner`。

## 6. 收尾
- 依 `.claude/rules/break-verification.md` 列出破壞驗證的做法，交給使用者自己執行
- 不修改任何 docs/ 底下的文件；有需要同步的內容，列出來告訴使用者
- 不可以修改 `.g.dart` 等產生的檔案