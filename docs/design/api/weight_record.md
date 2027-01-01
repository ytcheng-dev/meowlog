# WeightRecordApi

> 專案名稱：喵誌（MeowLog）
> 類別：`WeightRecordApi`（`api/weight_record_api.dart`）
> 最後修訂：2026/12/23（M4-3b）
> 說明：體重紀錄的 api，給前端（畫面）使用。通則見「entity 與 api 規範」（docs/design/entity與api規範.md）；使用的 entity 見 `WeightRecordEntity`（docs/design/entity/weight_record.md）、`CatEntity`（docs/design/entity/cat.md）。
> 使用的畫面：紀錄表單（`record_form`，docs/design/screens/record_form/README.md）

---

# 第一部分：使用方式

給呼叫 `WeightRecordApi` 的一方：有哪些方法、怎麼呼叫、回傳什麼、可能拋出哪些錯誤碼。

## 快速查表

| 方法 | 用途 |
|---|---|
| `create` | 新增一筆體重紀錄 |

## 方法

### `create`

#### 方法說明

為一隻未封存的貓新增一筆體重紀錄。

```dart
Future<int> create({required int catID, required DateTime eventDate, required int weightInGrams})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `catID` | `int` | 必填。貓。必須 ≥ 1，資料存在，而且未封存 |
| `eventDate` | `DateTime` | 必填。事件發生日期，只取日期部分。不可是未來的日期 |
| `weightInGrams` | `int` | 必填。體重，單位是公克。必須大於 0，不超過 30000 |

「未來的日期」以手機目前時區的今天判斷。

#### 輸出參數

`Future<int>`，新增的體重紀錄的 `wgtRecID`。

#### 錯誤

錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `WeightRecordErrorCode.invalidCatID` |
| `WeightRecordErrorCode.invalidEventDate` |
| `WeightRecordErrorCode.invalidWeightInGrams` |
| `WeightRecordErrorCode.catAlreadyArchived` |
| `CommonErrorCode.internal` |

## 錯誤碼總表

### `WeightRecordErrorCode`

| 錯誤碼 | 說明 |
|---|---|
| `invalidCatID` | `catID` 必須大於等於 1，且這隻貓必須存在 |
| `invalidEventDate` | `eventDate` 不可是未來的日期 |
| `invalidWeightInGrams` | `weightInGrams` 必須大於 0，且不超過 30000 |
| `catAlreadyArchived` | 這隻貓已經是封存狀態，不可新增紀錄 |

`CommonErrorCode` 見「entity 與 api 規範」第 4 段。
