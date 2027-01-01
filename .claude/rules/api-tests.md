---
paths:
  - "app/test/api/**/*.dart"
  - "app/test/helper/**/*.dart"
---

# api 測試慣例

開始前先讀 `docs/design/entity與api規範.md` 第 6 段、該資源的 api 文件 `docs/design/api/<資源>.md`，以及同目錄現有的測試檔（例如 `app/test/api/cat_api_test.dart`），維持相同結構。

## 檔案
- 一個 api 一個測試檔：`app/test/api/<api 檔名>_test.dart`
- 共用的測試資料與比對使用 `app/test/helper/<資源>_helper.dart`（與 entity 測試共用，寫法見 `.claude/rules/entity-tests.md`）

## 結構
- 整個檔案包在 `group('api/<api 檔名，不含副檔名>', ...)` 裡
- `setUp` 建立 `AppDatabase(NativeDatabase.memory())`，`tearDown` 執行 `await db.close()`；在 group 內定義 `AppDatabase getDB()` 傳給各測試函式
- 每個公開方法一個頂層函式 `void testXxx(AppDatabase Function() getDB)`，裡面用 `group('<方法名稱>', ...)` 包住該方法的所有 `test`
- 每個 `test` 自己從 `getDB()` 取得資料庫，再直接用建構子組裝 api 與它依賴的 entity、trans，例如 `CatApi(CatEntity(db))`
- api 依賴兩個以上的 entity、trans 或介面時，在測試檔寫一個頂層函式 `createXxxApi(AppDatabase db)` 組裝，每個 `test` 改呼叫它，例如 `feed_api_test.dart` 的 `createFeedApi`。trans 要和 api 使用同一個 entity 物件

## 必測項目
- 依 `docs/design/entity與api規範.md` 第 6 段「api」：api 文件錯誤表中，每個方法的每個錯誤碼都要有觸發測試
- 每個方法至少一個成功的測試；寫入類方法用 helper 直接讀資料庫確認結果，不透過要測的 api
- 會整理輸入的方法要驗證整理後的結果，例如文字去掉前後空白後才存入
- `watch` 方法：一般監看、監看中修改；`watchView` 另測監看中刪除（送出 `invalidID`）

## 寫法
- 錯誤測試的輸入，只讓要測的那條規則不成立，其他參數都給合法的值，避免先觸發別的錯誤碼
- 驗證錯誤一律比對錯誤碼：`isA<ApiException>().having((e) => e.code, 'code', XxxErrorCode.xxx)`
- 「監看中資料變動」用 `StreamQueue`。資料變動用 helper 直接操作資料庫，不透過 api，讓測試只受被測方法影響。建立後立刻 `addTearDown(queue.cancel)`，不在結尾取消
- 預期值直接寫出來，不以篩選或計算產生；需要變動前的識別碼清單時先複製（`[...ids]`）
- 會用到「今天」的測試，以 `clock` 套件的 `withClock(Clock.fixed(...), ...)` 固定現在時間，不依賴執行測試的日期（寫法見 `sync_api_test.dart`）。固定的時間不要放在午夜，讓「同一天但時間較晚」的參數可以驗證只比較年月日

## 不做的事
- 不測 entity 例外轉成的 `CommonErrorCode.internal`。轉換由 `api/util/guard.dart` 統一處理，由 `test/api/util/guard_test.dart` 負責。api 自己判斷出 `internal` 的情境（例如 `SyncApi`）照常測試
- 不要自行做破壞驗證，那由使用者自己做