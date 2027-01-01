# CareDimensionApi

> 專案名稱：喵誌（MeowLog）
> 類別：`CareDimensionApi`（`api/care_dimension_api.dart`）
> 最後修訂：2026/10/25（M3-2）
> 說明：面向與選項的 api，給前端（畫面）使用。通則見「entity 與 api 規範」（docs/design/entity與api規範.md）。使用的 entity 見 `CareDimensionEntity`（docs/design/entity/care_dimension.md）與 `CareDimensionOptionEntity`（docs/design/entity/care_dimension_option.md）。輸出的 model 欄位見「model 查表」（docs/design/models.md）。
> 使用的畫面：飼料詳細頁（`feed_detail`，docs/design/screens/feed_detail/README.md）

---

# 第一部分：使用方式

給呼叫 `CareDimensionApi` 的一方：有哪些方法、怎麼呼叫、回傳什麼、可能拋出哪些錯誤碼。

## 快速查表

| 方法 | 用途 |
|---|---|
| `list` | 讀取面向的列表，可以依照護類別與內部代碼篩選 |
| `listOptions` | 讀取一個面向的選項 |

## 用詞

- 面向：某一種紀錄底下的一個觀察角度，例如「接受度」「飼料顆粒大小」。App 內建 6 個，使用者不能新增或刪除（「資料結構初稿」docs/design/資料結構初稿.md 的 `careDimensions`）
- 選項：一個面向底下可以選的值，例如接受度的「喜歡」。MVP 使用內建的預設選項，v1.1 的 F27 快捷選項管理才能編輯
- 一個面向以照護類別（`category`）加上內部代碼（`code`）識別。內部代碼使用 `CareDimensionCode`（`constants/care_dimension_code.dart`）的常數，不要直接寫字串：

| 常數 | 照護類別 | 面向 |
|---|---|---|
| `CareDimensionCode.feedAcceptance` | `CareCategory.feed` | 接受度 |
| `CareDimensionCode.feedGranuleSize` | `CareCategory.feed` | 飼料顆粒大小 |
| `CareDimensionCode.stoolGranuleSize` | `CareCategory.excretion` | 排便顆粒大小 |
| `CareDimensionCode.stoolTexture` | `CareCategory.excretion` | 排便性狀 |
| `CareDimensionCode.urineCondition` | `CareCategory.excretion` | 尿液狀況 |
| `CareDimensionCode.waterLevel` | `CareCategory.water` | 飲水程度 |

常數的值見「資料結構初稿」的 `careDimensions` 內建資料的 `code` 欄。

## 讀取選項的建議呼叫順序

1. 以 `list(category: ..., code: ...)` 找出面向，取得它的 `careDimID`
2. 以 `listOptions(careDimID)` 讀取選項

- 面向是內建資料，第 1 步一定會找到一筆。找不到表示資料庫有問題，畫面當成讀取失敗

例如飼料詳細頁讀取接受度的選項：

```dart
final dims = await api.list(category: CareCategory.feed, code: CareDimensionCode.feedAcceptance);
final options = await api.listOptions(dims.single.careDimID);
```

## 方法

### `list`

#### 方法說明

讀取面向的列表，依 `careDimID` 由小到大排序。條件之間是「而且」的關係。

```dart
Future<List<CareDimension>> list({CareCategory? category, String? code, int? pageNo, int? pageSize})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `category` | `CareCategory?` | 選填。只列這個照護類別的面向。`null` 表示不篩選 |
| `code` | `String?` | 選填。只列這個內部代碼的面向，使用 `CareDimensionCode` 的常數。`null` 表示不篩選 |
| `pageNo` | `int?` | 選填。第幾頁，從 1 開始。`null` 表示第 1 頁。指定時必須指定 `pageSize` |
| `pageSize` | `int?` | 選填。一頁幾筆。`null` 表示不分頁，取全部 |

#### 輸出參數

`Future<List<CareDimension>>`，符合條件的 `CareDimension` 列表（model 欄位見 docs/design/models.md）。沒有符合的面向時為空列表。同時給 `category` 與 `code` 時，最多一筆。

#### 錯誤

錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `CommonErrorCode.invalidPagination` |
| `CommonErrorCode.internal` |

### `listOptions`

#### 方法說明

讀取一個面向的選項，依 `sortOrder` 由小到大排序，相同時依 `careDimOptID` 由小到大。

```dart
Future<List<CareDimensionOption>> listOptions(int careDimID, {int? pageNo, int? pageSize})
```

#### 輸入參數

| 參數 | 型別 | 說明 |
|---|---|---|
| `careDimID` | `int` | 面向。必須 ≥ 1，且資料存在 |
| `pageNo` | `int?` | 選填。第幾頁，從 1 開始。`null` 表示第 1 頁。指定時必須指定 `pageSize` |
| `pageSize` | `int?` | 選填。一頁幾筆。`null` 表示不分頁，取全部 |

#### 輸出參數

`Future<List<CareDimensionOption>>`，這個面向的 `CareDimensionOption` 列表（model 欄位見 docs/design/models.md）。沒有選項時為空列表。

#### 錯誤

錯誤碼的說明見文件最後的「錯誤碼總表」。

| 錯誤碼 |
|---|
| `CareDimensionErrorCode.invalidID` |
| `CommonErrorCode.invalidPagination` |
| `CommonErrorCode.internal` |

## 錯誤碼總表

### `CareDimensionErrorCode`

| 錯誤碼 | 說明 |
|---|---|
| `invalidID` | `careDimID` 必須大於等於 1，且這筆資料必須存在 |

`CommonErrorCode` 見「entity 與 api 規範」第 4 段。
