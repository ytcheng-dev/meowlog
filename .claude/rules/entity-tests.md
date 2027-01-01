---
paths:
  - "app/test/entity/**/*.dart"
  - "app/test/helper/**/*.dart"
---

# entity 測試慣例

開始前先讀 `docs/design/entity與api規範.md` 第 6 段，以及同目錄現有的測試檔（例如 `app/test/entity/cat_entity_test.dart`），維持相同結構。
`app/test/entity/trans/` 底下的 trans 測試：檔案為 `app/test/entity/trans/<trans 檔名>_test.dart`，group 名稱為 `entity/trans/<trans 檔名，不含副檔名>`。「結構」「helper」「寫法」沿用本文件，「必測項目」改依「docs/design/entity與api規範.md」第 6 段的「trans」。

## 檔案
- 一個 entity 一個測試檔：`app/test/entity/<entity 檔名>_test.dart`
- 共用的測試資料與比對放在 helper：`app/test/helper/<資源>_helper.dart`，寫成 `abstract final class XxxHelper` 的靜態成員；entity 和 api 的測試共用同一個 helper

## 結構
- 整個檔案包在 `group('entity/<entity 檔名，不含副檔名>', ...)` 裡
- `setUp` 建立 `AppDatabase(NativeDatabase.memory())`，`tearDown` 執行 `await db.close()`；在 group 內定義 `AppDatabase getDB()` 傳給各測試函式
- 每個方法一個頂層函式 `void testXxx(AppDatabase Function() getDB)`，裡面用 `group('<方法名稱>', ...)` 包住該方法的所有 `test`
- 每個 `test` 自己從 `getDB()` 取得資料庫，再直接用建構子建立 entity：`XxxEntity(db)`

## helper
- 預設資料：`static const List<XxxSeed> defaultXxx`（`XxxSeed` 為 record 的 `typedef`）；`setDefaultData(db)` 依序寫入並回傳識別碼清單
- 附屬資料表（有外鍵參照其他表，例如 `feedAcceptances`、`careDimensionOptions`）：`XxxSeed` 以 index 指定所屬的資料（例如 `feedIndex`、`catIndex`），index 對應被參照表的 helper 的預設資料。`setDefaultData` 先呼叫被參照表的 helper 的 `setDefaultData`，再寫入自己的資料，回傳 `typedef XxxDefaultIDs`（record，包含被參照表的識別碼清單與自己的 `ids`）。範例見 `app/test/helper/feed_acceptance_helper.dart`
- 準備與確認資料直接操作資料庫，不經過要測的 entity：`insertXxx`、`queryXxx`、`updateXxx`、`deleteXxx`
- 比對：`expectAXxx`（單筆，只比對有給的欄位）、`expectXxxs(results, ids, expectedIndexes)`（列表，依預設資料的 index 比對）。附屬資料表改為 `expectXxxs(results, data, expectedIndexes)`，`data` 是 `XxxDefaultIDs`，一併比對外鍵欄位

## 必測項目
- 依 `docs/design/entity與api規範.md` 第 6 段「entity」列出的項目，7 個基本方法都要測

## 寫法
- 「監看中資料變動」用 `StreamQueue`（`package:async/async.dart`）：確認收到第一筆後才改資料，再驗證下一筆。建立後立刻 `addTearDown(queue.cancel)`，不在結尾取消。不用 `take(n).toList()` 或 `emitsInOrder` 搭配「先訂閱就改資料」
- 只驗證第一筆時用 `await expectLater(stream, emits(...))` 或 `await stream.first`
- 預期值直接寫出來（例如預設資料的 index `[0, 2, 4, 6, 8]`），不以篩選或計算產生；資料改變後與預設資料不一致的欄位，只比對識別碼
- 需要變動前的識別碼清單時先複製（`[...ids]`），不寫死筆數

## 不做的事
- 不要自行做破壞驗證，那由使用者自己做