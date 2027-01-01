---
paths:
  - "app/lib/screens/**"
  - "app/lib/widgets/**"
  - "app/test/screens/**"
  - "app/test/widgets/**"
---

# 介面慣例（畫面與 widget 共用）

畫面(app/lib/screens/)專屬的規則見 `.claude/rules/screens.md`，widget (app/lib/widgets/)專屬的規則見 `.claude/rules/widgets.md`。

## 樣式
- 顏色、字級只透過 `Theme.of(context)` 取得（`colorScheme`、`textTheme`）；不寫色值（`Color(0xFF...)`、`Colors.xxx`），不寫字級數值
- 背景用某個配色角色時，上面的文字與圖示用對應的 `onXxx` 角色。「元件規格」另外指定了文字顏色時，以「元件規格」為準
- 間距一律使用 `app/lib/styles/layout_css.dart` 的 `Spacing.xs`～`Spacing.xxl`；沒有合適的等級時，先停下來詢問使用者，不要自行寫數值
- 圓角一律使用 `app/lib/styles/layout_css.dart` 的 `CornerRadius`。沒有合適的等級時，先停下來詢問使用者，不要自行寫數值
- 停用時的不透明度一律使用 `app/lib/styles/layout_css.dart` 的 `Opacities.disabled`。Material 元件本身已有停用外觀的，沿用 Material 預設，不另外設定
- 元件自己的尺寸（例如圖示方塊的邊長、固定的寬度），不是間距或圓角的等級，寫成元件檔開頭的私有常數，例如 `CatSummaryCard` 的 `_avatarDiameter`。不放進 `layout_css.dart`，因為那裡只放全 App 共用的等級
- 元件樣式以 `ThemeData` 的元件主題為準，不在畫面上個別設定；確實需要微調時，用 `copyWith` 在 Theme 的樣式上修改
- 各用途對應的字級角色、間距等級，見「docs/design/視覺規格.md」

## 介面原則（見「docs/design/介面設計規範.md」）
- 健康資料不使用紅、橘、黃、綠；`error`、`tertiary` 只用於刪除等無法復原的操作與系統錯誤訊息
- 畫面文字不使用驚嘆號；用語保持中性，不做醫療式警告
- 可點擊區域至少 48×48dp
- 圖示：規格有指定的照規格；沒有指定的，先停下來詢問使用者

## 測試
- 用 `testWidgets`；待測的 widget 一律包在 `MaterialApp(theme: lightTheme, home: ...)` 裡，畫面與 widget 各自另外要包的東西見各自的 rule
- 同一段文字可能同時出現在多處（例如標題與按鈕、導覽列標籤、輸入框裡的值）：用 `find.descendant` 或 `find.widgetWithText` 指定範圍，不要只用 `find.text`
- 驗證畫面的組成與互動（顯示了哪些元素、點擊後切換到什麼），不驗證顏色、字級等樣式數值
- 建立待測對象的寫法定義成頂層輔助函式（例如 `Future<void> pumpCatOverviewScreen(WidgetTester tester)`、`Future<void> pumpCatSummaryCard(WidgetTester tester, ...)`），各測試共用
- 測試依性質分組成頂層函式（例如標題列、導覽、某個區塊的內容），函式簽名為 `void testXxx()`，一個函式內可以有多個 `testWidgets(...)`；在 group 裡依序呼叫
- 多步驟的互動測試，每一步之後都確認中間狀態，不只驗證最後的結果
- 要驗證無障礙標示時，以 `final SemanticsHandle handle = tester.ensureSemantics();` 開啟，在測試的最後呼叫 `handle.dispose()`。不用 `addTearDown`，因為測試框架在執行 `addTearDown` 之前，就會檢查 handle 有沒有釋放
- 一般的 `Text` 沒有自己的無障礙節點，會和附近的文字合成同一個節點的標籤。找這類文字時，用 `find.semantics.byLabel(RegExp(r'^文字$', multiLine: true))` 找獨立的一行，不要求整個標籤相等。要驗證某個元件不出現在無障礙標示時，檢查它特有的標示不存在，例如選項晶片的單選項目（`inMutuallyExclusiveGroup`）