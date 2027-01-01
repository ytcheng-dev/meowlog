# model 查表

> 專案名稱：喵誌（MeowLog）
> 最後修訂：2026/12/22（M4-3a）
> 說明：api 與 entity 輸出的 model（`models/`）欄位查表。只收錄目前有 api 或 entity 使用的 model，其他 model 在對應的 api 或 entity 文件撰寫時補上。model 與資料表一一對應（drift 的 `@UseRowClass`），資料表的儲存格式與限制見「資料結構初稿」（docs/design/資料結構初稿.md）。

---

## 快速查表

| model | 檔案 | 對應的資料表 | 內容 |
|---|---|---|---|
| `Cat` | `models/cat.dart` | `cats` | 一隻貓的基本資料 |
| `SyncMeta` | `models/sync_meta.dart` | `syncMetas` | 整個資料庫的同步狀態，只有一筆 |
| `Feed` | `models/feed.dart` | `feeds` | 一款飼料 |
| `FeedAcceptance` | `models/feed_acceptance.dart` | `feedAcceptances` | 一隻貓對一款飼料的接受度與備註 |
| `CareDimension` | `models/care_dimension.dart` | `careDimensions` | 一個面向 |
| `CareDimensionOption` | `models/care_dimension_option.dart` | `careDimensionOptions` | 一個面向底下的一個選項 |
| `SymptomRecord` | `models/symptom_record.dart` | `symptomRecords` | 一筆症狀紀錄 |
| `WeightRecord` | `models/weight_record.dart` | `weightRecords` | 一筆體重紀錄 |

## 詳細說明

### `Cat`

一隻貓的基本資料。

| 欄位 | 型別 | 說明 |
|---|---|---|
| `catID` | `int` | 貓的識別碼，≥ 1 |
| `name` | `String` | 名字；經由 `CatApi` 寫入的名字不會是空字串，前後也沒有空白 |
| `birthDate` | `DateTime?` | 生日／領養日，只有日期：本地時間的當天 00:00:00；`null` 表示沒有填 |
| `isArchived` | `bool` | 是否已封存 |

### `SyncMeta`

整個資料庫的同步狀態，只有一筆。

| 欄位 | 型別 | 說明 |
|---|---|---|
| `syncMetaID` | `int` | 固定是 1 |
| `googleAccountEmail` | `String?` | 目前登入的 Google 帳號。`null` 表示尚未登入 |
| `lastSyncedAt` | `DateTime?` | 最後同步時間，UTC。`null` 表示登入後還沒同步過 |
| `localModifiedAt` | `DateTime?` | 本機最後修改時間，UTC。`null` 表示安裝後還沒有任何變動 |
| `lastBackupID` | `String?` | 上次上傳或還原的備份編號。`null` 表示登入後還沒同步過 |

### `Feed`

一款飼料。

| 欄位 | 型別 | 說明 |
|---|---|---|
| `feedID` | `int` | 飼料的識別碼，≥ 1 |
| `foodName` | `String` | 品牌／品名。經由 `FeedApi` 寫入的品名不會是空字串，前後也沒有空白 |
| `startDate` | `DateTime?` | 開始吃的日期，只有日期：本地時間的當天 00:00:00。`null` 表示沒有填 |
| `endDate` | `DateTime?` | 結束吃的日期，只有日期：本地時間的當天 00:00:00。`null` 表示沒有填 |
| `feedGranuleOptText` | `String?` | 飼料顆粒大小的選項文字快照。`null` 表示沒有填 |
| `note` | `String?` | 備註。`null` 表示沒有填 |

### `FeedAcceptance`

一隻貓對一款飼料的接受度與備註。

| 欄位 | 型別 | 說明 |
|---|---|---|
| `feedAcptID` | `int` | 接受度的識別碼，≥ 1。api 不以它指定資料，呼叫的一方用不到 |
| `feedID` | `int` | 所屬的飼料 |
| `catID` | `int` | 評價的貓 |
| `acceptanceOptText` | `String?` | 接受度的選項文字快照。`null` 表示未評價 |
| `note` | `String?` | 接受度備註。`null` 表示沒有備註 |

### `CareDimension`

一個面向。

| 欄位 | 型別 | 說明 |
|---|---|---|
| `careDimID` | `int` | 面向的識別碼，≥ 1 |
| `category` | `CareCategory` | 照護類別 |
| `code` | `String` | 內部代碼，只在同一個照護類別內唯一。值對應 `CareDimensionCode` 的常數 |
| `label` | `String` | 顯示名稱，例如「飼料顆粒大小」 |

### `CareDimensionOption`

一個面向底下的一個選項。

| 欄位 | 型別 | 說明 |
|---|---|---|
| `careDimOptID` | `int` | 選項的識別碼，≥ 1 |
| `careDimID` | `int` | 所屬的面向 |
| `optText` | `String` | 選項文字 |
| `sortOrder` | `int` | 排序順序，由小到大排列 |

### `SymptomRecord`

一筆症狀紀錄。

| 欄位 | 型別 | 說明 |
|---|---|---|
| `symRecID` | `int` | 症狀紀錄的識別碼，≥ 1 |
| `catID` | `int` | 這筆紀錄屬於哪隻貓 |
| `eventDate` | `DateTime` | 事件發生日期，只有日期：本地時間的當天 00:00:00 |
| `symptomType` | `SymptomType` | 症狀類型：`SymptomType.vomiting`（嘔吐）、`SymptomType.other`（其他） |
| `note` | `String?` | 備註。`null` 表示沒有填 |

### `WeightRecord`

一筆體重紀錄。

| 欄位 | 型別 | 說明 |
|---|---|---|
| `wgtRecID` | `int` | 體重紀錄的識別碼，≥ 1 |
| `catID` | `int` | 這筆紀錄屬於哪隻貓 |
| `eventDate` | `DateTime` | 事件發生日期，只有日期：本地時間的當天 00:00:00 |
| `weightInGrams` | `int` | 體重，單位是公克 |
| `note` | `String?` | 備註。`null` 表示沒有填 |
