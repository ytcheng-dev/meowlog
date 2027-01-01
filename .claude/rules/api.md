---
paths:
  - "app/lib/api/**/*.dart"
---

# api 寫法

開始前先讀 `docs/design/entity與api規範.md` 第 1、3、4 段，以及該資源的 api 文件 `docs/design/api/<資源>.md`。方法、參數、錯誤碼依 api 文件實作；文件與實作需求不一致時，先詢問使用者，不要自行決定。

## 檔案與類別
- 每個資源一個 api：`app/lib/api/<資源的 snake_case>_api.dart`，類別 `XxxApi`（例如 `cat_api.dart`、`CatApi`）
- 建構子接收需要的 entity 與 trans：`XxxApi(this._xxxEntity, this._xxxTrans)`；不依賴 Riverpod
- 檔案開頭以 `export ... show` 匯出 `ApiException`、`ApiErrorCode`、`CommonErrorCode` 與自己的錯誤碼 enum

## 方法結構
- 每個方法分成公開與私有兩個：
  - `Future` 方法：`Future<T> xxx(...) { return guardApiCall(() => _xxx(...)); }`，私有方法為 `async`
  - `Stream` 方法：`Stream<T> watchXxx(...) { return guardApiStream(() => _watchXxx(...)); }`，私有方法為 `async*`
- 檢查與呼叫 entity 都寫在私有方法裡；公開方法只做包裝
- 私有方法依序寫四個區塊註解，沒有內容的區塊也保留：
  - `// checkIn`：單一參數本身的檢查（識別碼 ≥ 1、文字去掉空白後不是空字串）
  - `// checkArguments`：參數之間的關係（`xxx` 和 `clearXxx` 不可同時給、`update` 至少要有一個欄位、區間、分頁）
  - `// checkPermission`：依資料庫目前的狀態檢查（資料是否存在、目前狀態是否允許這個操作）
  - `// run`：呼叫 entity
- `watch` 方法：
  - 不需要檢查 entity 每次送出的結果時，`run` 寫 `yield* _xxxEntity.watchXxx(...)`
  - 需要檢查每次送出的結果時，用 `await for`：`checkIn`、`checkArguments` 放在迴圈前面；`checkPermission`、`run` 放在迴圈裡面

## 共用檢查
- 識別碼：`checkID(id, XxxErrorCode.invalidID)`（`api/util/check_util.dart`）
- 分頁：`checkPagination(pageNo, pageSize)`（`api/util/check_util.dart`），寫在 `checkArguments`
- 文字：`trimNotEmpty(value, XxxErrorCode.invalidXxx)`，存入去掉空白後的回傳值；選填參數寫成 `value == null ? null : trimNotEmpty(...)`
- 資料是否存在：寫成私有方法 `_requireXxx(id)`，以 entity 的 `query` 讀出，查不到時拋出 `invalidID`；不用 entity 回傳的影響筆數判斷
- `update` 沒有任何欄位時，必須在呼叫 entity 前拋出 `CommonErrorCode.noFieldToUpdate`
- 需要「現在時間」（例如判斷日期是不是未來）時，依「docs/design/開發規範.md」第 2 段使用 `clock.now()`，不直接用 `DateTime.now()`

## 錯誤
- 只拋出 `ApiException`，錯誤碼只用自己資源的 enum 和 `CommonErrorCode`
- 新的錯誤碼加在 `api/errors/api_error_code.dart`；名稱與 `message` 依該資源 api 文件（`docs/design/api/<資源>.md`）最後的「錯誤碼總表」，`CommonErrorCode` 依 `docs/design/entity與api規範.md` 第 4 段；`message` 與表中的「說明」一致，但去掉 Markdown 的反引號；文件還沒有的錯誤碼，先詢問使用者，不要自行命名
- 不寫 `try`／`catch`：底層錯誤由 `guardApiCall`／`guardApiStream` 統一轉成 `CommonErrorCode.internal`
- `detail` 不可放資料庫錯誤訊息、SQL 等後端內部資訊

## 不做的事
- 不直接操作資料庫：不 import `db/`，不使用 `XxxCompanion`
- 不 import `providers/`、`screens/`