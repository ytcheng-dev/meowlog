---
paths:
  - "app/lib/db/**"
  - "app/lib/models/**"
  - "app/lib/constants/**"
---

# drift 資料表慣例

## 檔案與命名
- 表：`app/lib/db/<表名 snake_case>.dart`，類別名稱為複數大駝峰（`feeds` → `Feeds`）
- model：`app/lib/models/<單數 snake_case>.dart`，類別名稱為單數大駝峰（`Feed`）
- 欄位名稱與「docs/design/資料結構初稿.md」完全一致；SQL 名稱由 build.yaml 設定為駝峰，與 Dart 名稱相同
- 欄位名稱不可與 `Table` 的建構方法同名（`text`、`integer`、`boolean`、`real`、`dateTime`、`blob` 等）；規格中出現這種名稱時，停下來詢問使用者
- 一個 enum 一個檔案，檔名是 enum 名稱的 snake_case

## Table 寫法
- 一律用 `late final 欄位 = ...()();` 寫法；使用 `.check(...)` 引用欄位自己時，必須明確標註型別，例如 `late final Column<String> x = ...`
- 主鍵：`integer().autoIncrement()()`
- 選填欄位加 `.nullable()`；其餘皆為必填
- 預設值用 `withDefault(const Constant(...))`，不用 `clientDefault`
- 外鍵：`integer().references(被參照的表類別, #被參照的欄位)()`
  - 「docs/design/資料結構初稿.md」的「外鍵的刪除行為」列出的外鍵，加上 `onDelete: KeyAction.cascade`，寫成 `integer().references(被參照的表類別, #被參照的欄位, onDelete: KeyAction.cascade)()`。沒有列出的外鍵不加 `onDelete`
- 選項類欄位（Dart enum）：enum 放在 `app/lib/constants/`；欄位寫成 `textEnum<E>().check(欄位.isIn(E.values.map((e) => e.name)))()`
- 只有日期的欄位（`eventDate`、`startDate`、`birthDate` 等）：`text().map(const DateOnlyConverter())`，加上 `.check(isDateOnlyText(欄位))`，兩者都在 `app/lib/db/converters/date_only_converter.dart`
- 表類別加上 `@UseRowClass(對應的 model)`
- 複合唯一限制：在表類別覆寫 `@override List<Set<Column>> get uniqueKeys => [{欄位A, 欄位B}];`（getter 寫法，不用 `late final`）
- 時間（時:分）欄位：`text().map(const TimeOnlyConverter())`，加上 `.check(isTimeOnlyText(欄位))`，兩者都在 `app/lib/db/converters/time_only_converter.dart`；model 型別為 `Duration`（從 00:00 起算）
- 跨欄位 CHECK：在受限制的欄位上用 `.check(...)` 加 drift 運算式，「若 P 則 Q」寫成 `P 的否定 | Q`，例如 `excretionType.equals(ExcretionType.stool.name) | 欄位.isNull()`
- 時間點（日期＋時間）欄位：`dateTime()`，不加 CHECK；寫入的值一律用 UTC（這是 api 層的責任）
- 不自動遞增的主鍵：`integer().withDefault(...)` 加上覆寫 `@override Set<Column> get primaryKey => {欄位};`。注意 INTEGER 單欄主鍵是 SQLite rowid 的別名，沒給值時會自動配發「目前最大值 + 1」，不會使用 DEFAULT
- 不可使用 `autoIncrement()` 的情況：主鍵必須是固定值時（`AUTOINCREMENT` 刪除的號碼不會重用）

## CHECK 的使用範圍
- 資料庫 CHECK 只檢查值的表示形式：日期格式、enum 名稱等，不符合就會讓 Dart 端讀不回來或資料無意義
- 業務上的合理性（例如數值大於 0、數值範圍、文字不能空白）不加 CHECK，由 api 層驗證

## export 規則
- 表檔案要 `export` 產生的程式碼會用到的東西：對應的 model、用到的 enum、用到的轉換器
- `app/lib/db/app_database.dart` 只 import 各表檔案，並把表加進 `@DriftDatabase(tables: [...])`

## model 寫法
- 純 Dart 類別，不 import drift
- 只放資料、不寫邏輯；所有欄位 `final`
- 具名參數建構子：必填欄位加 `required`，選填欄位型別加 `?`
- 型別：enum 欄位用 enum 型別，日期欄位用 `DateTime`

## 修改後的步驟
- 修改 `app/lib/db/` 底下的表檔案（包括 `.check(...)` 的內容）後，必須重跑 `dart run build_runner build`，`.g.dart` 才會更新
- 只修改 `app/lib/db/converters/` 裡的函式內容時不需要重跑，因為 `.g.dart` 只是呼叫這些函式

## 尚無慣例的情況（必須先停下來詢問使用者）
- 複合主鍵
- 任何上面沒有列出的 drift 寫法
- 表名本身不是複數（例如 `sync_meta`），無法依「表類別用複數、model 用單數」區分名稱時