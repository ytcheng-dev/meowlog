# entity 與 api 規範

> 專案名稱：喵誌（MeowLog）
> 最後修訂：2026/12/23（M4-3b）
> 說明：本文件收錄 `entity/`（包括 `entity/trans/`）、`api/`、`providers/` 的寫法通則。目錄結構、分層與命名見「開發規範」（docs/design/開發規範.md）第 3 段；各資源的方法清單與錯誤碼見 api 文件（docs/design/api/<資源>.md）、entity 文件（docs/design/entity/<資料表>.md）與 trans 文件（docs/design/entity/trans/<功能>.md）；model 的欄位見「model 查表」（docs/design/models.md）；畫面如何使用 api 見「畫面實作規範」（docs/design/畫面實作規範.md）。

---

## 1. 共通

- 分層：畫面 → `api/` → `entity/` → `db/`；api 不直接操作資料庫，只能透過 entity
- 需要在同一個 transaction 裡寫入多筆資料時，api 呼叫 `entity/trans/` 的 trans，由 trans 呼叫 entity（見第 2 段的「trans」）
- 讀取方法的命名：不加前綴的是一次性讀取，回傳 `Future`；加上 `watch` 前綴的是監看，回傳 `Stream`，資料變動時自動送出新的結果（drift 的 `watch()`）
- 讀取方式依畫面需求決定：需要在資料變動時自動更新的畫面，用 `watch` 方法並透過 `StreamProvider` 監看；只需要讀一次的畫面，用一次性方法

## 2. entity

entity 跟著資料表走，每張獨立資料表一個 entity（純關聯表不需要）。

**基本方法**：一律提供以下 7 個，特例另外加。

| 方法 | 參數 | 回傳 |
|---|---|---|
| `query` | 識別碼 | `Future<Model?>` |
| `watchQuery` | 識別碼 | `Stream<Model?>` |
| `list` | 條件、`pageNo`、`pageSize` | `Future<List<Model>>` |
| `watchList` | 條件 | `Stream<List<Model>>` |
| `create` | 欄位 | `Future<int>`（新資料的識別碼） |
| `update` | 識別碼、欄位 | `Future<int>`（影響筆數） |
| `delete` | 識別碼 | `Future<int>`（影響筆數） |

- 例外：`SyncMetaEntity` 不提供 `list`、`watchList`、`create`、`delete`。因為 `syncMetas` 記錄的是整個資料庫的同步狀態，只會有一筆，由建立資料庫時自動寫入
- 例外：`CareDimensionEntity` 不提供 `create`、`update`、`delete`。因為面向是 App 內建的 6 筆，由建立資料庫時寫入，使用者不能新增或刪除
- 例外：`DatabaseInfoEntity` 沒有對應的資料表，不提供 7 個基本方法，只提供本機資料庫本身的資訊（例如 `schemaVersion`）。因為 api 不直接操作 `AppDatabase`，api 需要的資料庫本身的資訊都經過它取得（docs/design/entity/database_info.md）

**`create`**
- 自動遞增的主鍵以外，每個欄位都是參數
- 不可為 null 且沒有預設值的欄位：`required`
- 可為 null 的欄位：選填，沒傳就存 `null`
- 有預設值的欄位：選填，沒傳就用資料庫的預設值

**`update`**
- 指定識別碼更新一筆
- 欄位參數為 `null` 表示不更新這個欄位
- 可為 null 的欄位另有 `clearXxx` 旗標，`true` 表示把該欄位清成 `null`；不可為 null 的欄位沒有 `clearXxx`
- `xxx` 和 `clearXxx` 同時給值時，以 `xxx` 為準，entity 不另外檢查
- 沒有任何要更新的欄位時，drift 不執行更新，回傳 0（與資料不存在相同）

**`list`／`watchList` 的條件**
- 都是具名的選填參數，`null` 表示不使用這個條件
- 等於：參數名稱和欄位名稱相同，例如 `isArchived`
- 區間：`<欄位名稱>From`、`<欄位名稱>To`，兩端都包含；只給其中一端就是開放區間
- 其他特殊條件特事特辦，參數名稱要寫出意思
- `list` 一律帶 `pageNo`、`pageSize`：`pageSize` 為 `null` 表示不分頁；`pageNo` 從 1 開始，`null` 表示第 1 頁；換算成查詢的筆數與略過筆數，統一使用 `entity/util/pagination.dart` 的 `toLimitOffset`；`watchList` 不分頁
- 排序固定寫在 entity 裡，依各表的規格決定

**寫入**
- 一律使用 drift 的 API（`into(...).insert`、`update(...)`、`delete(...)`），drift 才能通知監看的查詢
- 需要原生 SQL 時改用 `customUpdate`，並以 `updates` 宣告改動的表；不使用 `customStatement` 寫入資料
- `XxxCompanion` 只在 entity 內部使用；對外的方法使用一般參數與 model（「開發規範」第 3 段）

**trans**
- 用途：api 要在同一個 transaction 裡寫入多筆資料時使用，包括跨 entity，或同一個 entity 的多筆資料。只寫入一筆時，api 直接呼叫 entity
- 位置：`entity/trans/`，依功能一個檔案，例如 `entity/trans/feed_trans.dart` 的 `FeedTrans`。文件放在 `docs/design/entity/trans/<功能>.md`
- 只由 api 呼叫
- 從建構子接收 `AppDatabase`（用來開啟 transaction）與需要的 entity
- 每個方法以 `AppDatabase.transaction()` 開啟一個 transaction，在 callback 裡呼叫各 entity 的寫入方法。drift 會把 callback 裡對同一個資料庫物件的查詢放進這個 transaction，所以 entity 的方法不用改寫。任何一步拋出例外時，這個方法裡的寫入全部還原
- 和 entity 一樣不檢查輸入，也不包裝錯誤，資料庫的例外原樣拋出，由 api 處理
- transaction 會鎖住資料庫，內容要盡可能簡短。不需要還原的工作（檢查參數、讀取資料、判斷要變更哪些資料）都在 api 處理。api 準備好所有要變更的資料之後才交給 trans，trans 收到後直接寫入，不讀取、不判斷

## 3. api

api 跟著前端需要的資源走，不一定和資料表一對一：有些表沒有自己的 api，一個 api 也可以依賴多個 entity。

**設計原則**
- api 是為畫面服務的，但每個方法都要能脫離畫面的情境獨立成立。只看方法本身時，它做的事、回傳的結果與拋出的錯誤都要合理
- 例如 `SyncApi.signIn()` 的目的是登入。使用者取消時沒有達成目的，所以拋出錯誤，不是回傳 `false` 讓畫面判斷
- 例如 `SyncApi.signIn()` 回傳登入的帳號，因為不論呼叫的一方是誰，都會想知道登入了哪個帳號

**方法**
- 基本方法用到才實作：`view`、`watchView`、`list`、`watchList`、`create`、`update`、`delete`；一次性的 `view`／`list` 回傳 `Future`，`watchView`／`watchList` 回傳 `Stream`
- 特例另開方法，例如 `CatApi.setArchived()`，內部呼叫 entity 的 `update`
- 只開放前端需要的參數：例如新增時不需要指定的欄位，api 的 `create` 就不提供
- `update` 的 `xxx`／`clearXxx` 和 entity 相同
- `list`／`watchList` 的條件依前端需求開放，不必開放 entity 的所有條件；開放的條件沿用 entity 的參數名稱與規則
- `list` 一律帶 `pageNo`、`pageSize`；`watchList` 不分頁

**依賴**
- 從建構子接收需要的 entity 與 trans，不依賴 Riverpod
- 使用外部服務或本機資料庫檔案的 api，也從建構子接收 `interfaces/` 的介面，例如 `SyncApi`

**方法結構**
- 每個方法分成公開與私有兩個：公開方法只用錯誤包裝函式包住私有方法，例如 `create` 回傳 `guardApiCall(() => _create(...))`、`watchView` 回傳 `guardApiStream(() => _watchView(...))`；檢查與呼叫 entity 都寫在私有方法裡
- 私有方法依序分成四個區塊，以註解標示；沒有內容的區塊也保留註解

| 區塊 | 內容 |
|---|---|
| `// checkIn` | 單一參數本身的檢查：識別碼 ≥ 1、文字去掉空白後不是空字串 |
| `// checkArguments` | 參數之間的關係：`xxx` 和 `clearXxx` 不可同時給、`update` 至少要有一個欄位、區間、分頁 |
| `// checkPermission` | 依資料庫目前的狀態檢查：資料是否存在、目前狀態是否允許這個操作（例如 `alreadyArchived`） |
| `// run` | 呼叫 entity |

- `watch` 方法：entity 的 `watch` 方法在資料每次變動時，都會送出一次新的結果（`watchQuery` 送出一個 model 或 `null`，`watchList` 送出一個列表）
  - 不需要檢查每次送出的結果時（例如 `watchList` 原樣轉送列表），`run` 以 `yield*` 直接轉送 entity 的 `Stream`
  - 需要檢查每次送出的結果時（例如 `watchView` 要檢查 `watchQuery` 送出的是不是 `null`，也就是資料是否存在），以 `await for` 處理每次送出的結果：`checkIn`、`checkArguments` 放在迴圈前面，只檢查一次；`checkPermission`、`run` 放在迴圈裡面，每次送出都檢查

**共用檢查**
- 多個 api 都會用到的檢查放在 `api/util/check_util.dart`：
  - `checkID(id, code)`：識別碼小於 1 時，拋出指定的錯誤碼
  - `trimNotEmpty(value, code)`：去掉前後空白後是空字串時，拋出指定的錯誤碼；否則回傳去掉空白後的值
  - `checkPagination(pageNo, pageSize)`：分頁參數不合法時，拋出 `CommonErrorCode.invalidPagination`
  - `checkDateNotFuture(date, code, {detail})`：`date` 是未來的日期時，拋出指定的錯誤碼。只比較年月日，「今天」以 `clock.now()` 的本地日期為準
- 「讀出資料並確認存在」寫成各 api 的私有方法 `_requireXxx`，例如 `CatApi._requireCat(catID)` 回傳 `Cat`，查不到時拋出 `CatErrorCode.invalidID`

**輸入檢查**：方法內先檢查輸入，再呼叫 entity。
- 識別碼：必須 ≥ 1，且資料庫中有這筆資料
- 資料是否存在，在 `checkPermission` 區塊以 entity 的 `query` 讀出確認（`watch` 方法則檢查 `watchQuery` 每次送出的結果），查不到即為資料不存在；不以 entity 回傳的影響筆數判斷
- 文字：一律去掉前後空白後存入，中間的空白與換行保留；必填的文字去掉空白後是空字串，視為沒填；選填的文字去掉空白後是空字串，存成 `null`（`update` 時轉成 `clearXxx: true`）
- `update` 的 `xxx` 和 `clearXxx` 不可同時給值；也不可以什麼都沒給，這項檢查必須在呼叫 entity 之前進行（entity 對空的更新回傳 0，無法與資料不存在區分）
- 區間條件的 From 不可大於 To
- `pageSize`、`pageNo` 有給時必須大於等於 1；指定 `pageNo` 時必須指定 `pageSize`

**api 文件**
- 一個 api 一份文件：`docs/design/api/<資源>.md`。分成兩部分，讓呼叫的一方不用讀實作細節
- 第一部分「使用方式」，給呼叫的一方：
  - 快速查表
  - 用詞、建議的呼叫順序：需要時才寫
  - 方法：每個方法的方法說明、輸入參數、輸出參數、錯誤
  - 回傳值的類別：有自訂的類別時才寫
  - 錯誤碼總表
- 每個方法的「錯誤」只列出錯誤碼的名稱，包括 `CommonErrorCode.internal`。錯誤碼的說明只寫在錯誤碼總表
- 第二部分「實作」，給實作與維護的人：設計的理由、判斷規則、每個方法的處理流程、錯誤的轉換
  - 處理流程表的「錯誤」欄，列出這一步拋出的錯誤碼。呼叫介面的那一步，也列出介面的例外轉換後的錯誤碼
- 方法單純、沒有需要另外說明的實作時，省略第二部分，例如 `CatApi`
- 範本：`docs/design/api/cat.md`（只有第一部分）、`docs/design/api/sync.md`（兩部分都有）

## 4. 錯誤處理

**原則**
- api 的錯誤是給前端工程師看的，不是給使用者看的；使用者看到的文字由畫面依錯誤碼自行撰寫（「畫面實作規範」第 4 段）
- api 的所有失敗都拋出 `ApiException`
- 前端不會收到 `ApiException` 以外的例外，也看不到資料庫或 entity 的錯誤內容

**`ApiException`**
- `code`：錯誤碼，前端依它判斷要做什麼
- `detail`：選填的補充說明，寫給前端工程師看，例如「catID = 0，必須 ≥ 1」；只用來閱讀，不可拿來比對；不可放後端內部的資訊（資料庫錯誤訊息、SQL 等）

**錯誤碼**
- 共同介面 `ApiErrorCode`，帶一段給前端工程師看的固定說明（`message`）
- 說明寫成前端工程師要遵守的規則（例如「name 去掉前後空白後不能是空字串」），而不是描述觸發條件；各資源 api 文件的錯誤表也依此撰寫
- 跨資源共用的錯誤碼放 `CommonErrorCode`；每個資源一個錯誤碼 enum（例如 `CatErrorCode`），都實作 `ApiErrorCode`
- 錯誤碼依它描述的資源歸屬；每個 api 只拋出自己資源的錯誤碼和 `CommonErrorCode`
- 同一個資源的識別碼，在該資源 api 的各個方法中共用同一個錯誤碼（`invalidID`）

**命名規則**

| 情況 | 命名 | 例子 |
|---|---|---|
| 這個資源自己的識別碼無效（值不合法或資料不存在） | `invalidID` | `CatErrorCode.invalidID` |
| 一般參數必填卻沒給（型別可為 `null`、但規則上必填的參數） | `<參數>Required` | 目前沒有使用 |
| 一般參數的值不合法（包括去掉空白後是空字串） | `invalid<參數>` | `CatErrorCode.invalidName`；接受度 api 的 `catID` 不合法：`FeedAcceptanceErrorCode.invalidCatID` |
| `xxx` 和 `clearXxx` 同時給值 | `<參數>Conflict` | `CatErrorCode.birthDateConflict` |
| 資料目前的狀態不允許這個操作 | 描述目前的狀態：`already<狀態>`、`not<狀態>` | `CatErrorCode.alreadyArchived`、`CatErrorCode.notArchived` |
| 其他資源目前的狀態不允許這個操作 | 資源名稱加上目前的狀態：`<資源>Already<狀態>`、`<資源>Not<狀態>` | `SymptomRecordErrorCode.catAlreadyArchived` |

同一個欄位作為識別碼和作為一般參數時，使用不同的錯誤碼：例如 `CatApi.watchView(catID)` 的 `catID` 是識別碼，用 `CatErrorCode.invalidID`；接受度 api 的 `catID` 是一般參數，用 `FeedAcceptanceErrorCode.invalidCatID`。

**`CommonErrorCode`**

| 錯誤碼 | 說明 |
|---|---|
| `internal` | 後端處理失敗 |
| `noFieldToUpdate` | 缺少目標資料的更新內容 |
| `invalidPagination` | `pageSize`、`pageNo` 必須大於等於 1；指定 `pageNo` 時必須指定 `pageSize` |
| `invalidRange` | 區間條件的 `From` 不可大於 `To` |

`invalidRange` 的 `detail` 說明是哪個欄位。

**底層錯誤**
- entity 或資料庫拋出的例外，api 一律接住：開發模式下（`kDebugMode`）把原始錯誤與堆疊印到主控台，再改拋 `ApiException(CommonErrorCode.internal)`，不帶 `detail`
- 包裝由 api 內共用的包裝函式處理（`api/util/guard.dart`：`Future` 版為 `guardApiCall`，`Stream` 版為 `guardApiStream`），`ApiException` 原樣放行；各 api 方法不各自寫 `try`／`catch`
- 例外：使用 `interfaces/` 介面的 api，要在私有方法裡先把介面的例外轉成 `ApiException`，否則 `guardApiCall` 會把它們都轉成 `CommonErrorCode.internal`。轉換集中寫在一個私有方法，例如 `SyncApi` 的錯誤轉換（docs/design/api/sync.md 的「錯誤的轉換」）

**`watch` 方法**
- 所有錯誤（包括參數檢查）都以錯誤事件的形式經由 `Stream` 送出，不在呼叫當下拋出
- `watchView` 回傳 `Stream<Model>`：送出的資料一定存在；資料不存在時（一開始就不存在，或監看途中被刪除）送出識別碼的 `invalidID`

**檔案**
- 所有錯誤碼（`ApiErrorCode` 介面與各 enum）放在 `api/errors/api_error_code.dart`；錯誤碼只有 api 和使用 api 的畫面會用到，所以不放 `constants/`
- `ApiException` 放在 `api/errors/api_exception.dart`
- `api/errors/` 放 api 對外的錯誤定義；`api/util/` 放只有 api 內部使用的輔助程式（例如錯誤包裝函式、共用的檢查函式）
- 每個 api 檔以 `export ... show` 只匯出自己相關的定義：`ApiException`、`ApiErrorCode`、`CommonErrorCode` 與自己的錯誤碼 enum
- 畫面取得 api 與 import 的方式見「畫面實作規範」第 2 段

## 5. providers

**檔案**

| 檔案 | 內容 |
|---|---|
| `providers/app_database_provider.dart` | `appDatabaseProvider`：以 `driftDatabase(name: 'meowlog')` 建立 App 用的連線，`ref.onDispose(db.close)` 在釋放時關閉 |
| `providers/entity_providers.dart` | 每個 entity 一個 provider，例如 `catEntityProvider` |
| `providers/trans_providers.dart` | 每個 trans 一個 provider，例如 `feedTransProvider` |
| `providers/api_providers.dart` | 每個 api 一個 provider，例如 `catApiProvider` |

- entity、trans、api 的 provider 使用基本的 `Provider`，以 `ref.watch` 取得依賴後傳入建構子。組裝的順序是 `AppDatabase`、entity、trans、api
- 畫面監看用的 `StreamProvider` 寫法見「畫面實作規範」第 3 段
- `main.dart` 的 `ProviderScope` 全面關閉 Riverpod 3 的自動重試（`retry: (retryCount, error) => null`）：本機資料庫的錯誤不會隔幾秒就自己恢復，`invalidID` 重試也沒有意義；錯誤一律交給畫面的「重試」按鈕處理
- `providers/` 只負責組裝依賴，不另外寫測試，由畫面測試與實機執行間接驗證

## 6. 測試

**entity 與 api 共通**
- 不經過 provider，直接從建構子組裝，例如 `CatApi(CatEntity(AppDatabase(NativeDatabase.memory())))`
- 「監看中資料變動」的測試使用 `StreamQueue`（`async` 套件）：確認收到第一筆後才改資料，再驗證下一筆。`StreamQueue` 建立後立刻 `addTearDown(queue.cancel)`，不在測試結尾取消，因為測試失敗時結尾不會執行，`tearDown` 的 `db.close()` 會等到逾時。不使用「先訂閱就直接改資料」的寫法（`take(n).toList()`、`emitsInOrder`），以免依賴 drift 內部的執行順序
- 監看測試要驗證的就是「會不會送出新的結果」，而且送出與否不是由要測的程式碼直接決定時（例如依外鍵連鎖刪除時 drift 的通知），`queue.next` 加上 `.timeout(const Duration(seconds: 2))`。沒有送出時 2 秒就失敗，不用等到測試逾時（預設 30 秒）
- 預期值直接寫出來（例如預設資料的 index `[0, 2, 4, 6, 8]`），不以篩選或計算產生
- 需要變動前的識別碼清單時，先複製一份（`[...ids]`），不寫死筆數

**entity**
- 7 個基本方法都要有測試，至少包含以下項目：
  - `query`／`watchQuery`：不存在的識別碼回傳 `null`
  - `create`：給所有欄位；可為 null 的欄位不給時存 `null`；有預設值的欄位不給時使用預設值
  - `update`：每個欄位、每個 `clearXxx`、`xxx` 和 `clearXxx` 同時給值時以 `xxx` 為準、沒有任何欄位時回傳 0、不存在時回傳 0、只更新指定的那一筆
  - `delete`：不存在時回傳 0、只刪除指定的那一筆
  - `list`：沒有條件、每個條件、分頁（只給 `pageSize`；`pageSize` 與 `pageNo` 都給）
  - `watchQuery`：一般監看、監看中修改、監看中刪除（送出 `null`）
  - `watchList`：沒有條件、每個條件、監看中新增、監看中刪除；條件測試要包含「資料改變後進入或離開條件範圍」

**trans**
- 每個方法都要有測試，至少包含：所有寫入都成功，以及中途拋出例外時全部還原
- 還原的測試從建構子注入一個會在指定的那一步拋出例外的假 entity（繼承真的 entity，其他步驟照常寫入記憶體資料庫），再確認前面的寫入也沒有留下。因為 trans 收到的資料都是 api 檢查過的，很難只靠輸入讓寫入在中途失敗

**api**
- 涵蓋每個錯誤碼的觸發條件，驗證拋出的是 `ApiException` 與正確的錯誤碼

**畫面**
- 見「畫面實作規範」第 5 段
