---
paths:
  - "app/test/db/*_test.dart"
---

# 資料表 schema 測試慣例

## 檔案
- 一張表一個測試檔：`app/test/db/<表的 snake_case 名稱>_test.dart`（例如 `care_dimension_options_test.dart`）
- 新增測試檔前，先讀同目錄現有的測試檔，維持相同結構

## 結構
- 整個檔案包在 `group('db/<表檔名，不含副檔名>', ...)` 裡（例如 `db/care_dimension_options`）
- `setUp` 建立 `AppDatabase(NativeDatabase.memory())`，`tearDown` 執行 `await db.close()`
- 在 group 內定義 `AppDatabase getDB()`，傳給各測試函式；不要在 main() 直接把 `db` 傳出去（會在登記階段讀取未初始化的 late 變數）
- 測試依性質分組成頂層函式（例如主鍵、預設值、某個欄位的讀寫與限制），一個函式內可以有多個 `test(...)`；函式簽名為 `void testXxx(AppDatabase Function() getDB)`，在 group 裡依序呼叫

```dart
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/db/app_database.dart';
```

## 新增與查詢
- 新增資料一律用 `XxxCompanion.insert(...)`，不用一般建構子
- 查單筆：`await (db.select(db.xxx)..where((row) => row.xxxID.equals(id))).getSingle()`
- 有外鍵的表，先新增被參照的資料，再用它回傳的 ID
- 查單筆的寫法若重複多次，定義頂層輔助函式 `Future<Xxx> getXxx(AppDatabase db, int id)`
- 寫入後讀取的測試：寫入的值先存成區域變數（例如 `const costAmount = 1500;`），寫入與比對都使用這個變數，不要重複寫字面值
- 新建資料庫時會寫入預設資料（見 `.claude/rules/db-seeds.md`），`careDimensions`、`careDimensionOptions` 一開始就有資料：測試用的值不要與預設資料重複，也不要假設表一開始是空的

## 資料庫層限制的測試（CHECK、外鍵）
- 用原始 SQL 直接寫入，繞過 Dart 端的型別檢查：
  - 寫入用 `db.customStatement('INSERT INTO ... VALUES (?, ?)', [值...])`，不要用 `customSelect`
  - SQL 中的表名稱、欄位名稱用資料庫實際名稱（駝峰，與 Dart 名稱相同）
  - SQL 必須包含所有必填欄位，讓要測的限制成為唯一可能的失敗原因
- 檢查例外型別與訊息：`await expectLater(() => ..., throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('CHECK'))))`；外鍵用 `contains('FOREIGN KEY')`；唯一限制用 `contains('UNIQUE')`
- 同一個限制要測多個不合法的值時，在 `test` 外面用 `for` 迴圈，每個值各登記一個 `test`，測試名稱包含該值（例如 `'illegal startDate format: $value'`），讓失敗訊息能直接看出是哪個值

## 特定欄位類型
- enum 欄位：用原始 SQL 寫入一個不在 enum 裡的名稱，確認被 CHECK 擋下
- 只有日期的欄位（用 `DateOnlyConverter`）：
  - 用 `customSelect` 讀原始值，直接比對完整字串（例如 `'2026-01-05'`）
  - CHECK 測試至少包含三種不合法的值：`'abc'`、`'2026-1-5'`、`'2026-01-05 10:30'`
- 時間欄位（用 `TimeOnlyConverter`）：
  - 用 `customSelect` 讀原始值，直接比對完整字串（例如 `'09:05'`）
  - CHECK 測試至少包含：`'abc'`、`'9:05'`、`'25:00'`、`'09:05:00'`
- 跨欄位 CHECK：對每個受限制的欄位，分別測試「條件相符時可以寫入值」「條件不符時寫入值會被擋下」「值為 null 時一律可以寫入」
- 時間點欄位（`dateTime()`）：測試一律寫入 UTC 時間（`DateTime.utc(...)`），用 `customSelect` 讀原始值，比對完整字串（以 `Z` 結尾）；讀回的值要確認 `isUtc` 為 true

## 必測項目
- 主鍵使用 `autoIncrement()` 時，測試主鍵會自動遞增
- 每個可寫入的欄位：寫入後讀取的值相同
- 每個預設值
- 每個選填欄位：寫入 null 會成功
- 每個 CHECK、每個外鍵（寫法見上方「資料庫層限制的測試」）
- 每個加上 `onDelete: KeyAction.cascade` 的外鍵：刪除被參照的資料後，參照它的資料一併刪除，參照其他資料的不受影響。測試名稱為 `cascade delete <欄位>`，寫法參考 `app/test/db/feed_acceptances_test.dart` 的 `cascade delete catID`
- 每個複合唯一限制：相同組合寫入兩次會被擋下；只有部分欄位相同時（每個欄位各測一次）可以寫入

## 不做的事
- 不要自行做破壞驗證，那由使用者自己做