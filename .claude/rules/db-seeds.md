---
paths:
  - "app/lib/db/seeds/**"
  - "app/test/db/seeds/**"
---

# 預設資料（seed）慣例

## 用途與寫入時機
- 預設資料是新建資料庫時寫入的內建資料
- 寫入在 `AppDatabase` 的 `beforeOpen`：位於外鍵 PRAGMA 之後，且 `details.wasCreated` 為 true 時
- 每一組預設資料一個頂層私有函式，放在 `app/lib/db/app_database.dart`（例如 `_initCareDimensionSeed(AppDatabase db)`）；整批寫入包在一個 `transaction` 裡
- 預設資料只影響新安裝的使用者。MVP 1.0 之後若要讓已安裝的使用者也取得新的內建資料，需要撰寫 migration；遇到這種情況，先停下來詢問使用者

## 資料檔
- 資料檔：`app/lib/db/seeds/<主題>_seeds.dart`；測試：`app/test/db/seeds/<主題>_seeds_test.dart`
- 單筆資料用公開的 class：`const` 建構子、所有欄位 `final`、具名參數加 `required`
- 全部資料宣告為頂層 `const` List，名稱用 lowerCamelCase；不使用只有 static 成員的容器 class
- 資料內容以設計文件為準；資料檔不重新定義規格
- 有順序的子項目（例如選項）寫成依顯示順序排列的 List，不另外寫順序值；寫入時以 index（從 0 開始）作為順序欄位的值

## 測試（A＋B）
- import：`import 'package:drift/drift.dart' hide isNull, isNotNull;`
- B（驗證資料檔內容）：在測試中直接寫出定案內容（字面值），與資料檔比對；不可拿資料檔本身當預期值
- A（驗證寫入機制）：以資料檔為預期值，確認新建資料庫後，資料庫內容與資料檔一致
  - 確認總筆數與資料檔一致（避免重複或多寫）
  - 用能唯一識別一筆資料的欄位查詢（見「資料結構初稿」的唯一限制），不可假設主鍵值或寫入順序
  - 有順序的子項目，查詢時依順序欄位排序；先比對筆數，再逐筆比對內容與順序值
- 多筆資料時，在 `test` 外面用 `for` 迴圈，每筆各登記一個 `test`，測試名稱包含能識別該筆的值
- `expect(實際值, 預期值)`：第一個參數是資料庫或資料檔的值，第二個是預期值