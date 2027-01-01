---
paths:
  - "app/lib/main.dart"
  - "app/lib/screens/**"
  - "app/test/screens/**"
---

# 畫面慣例

樣式、介面原則與共用的測試慣例見 `.claude/rules/ui.md`。

## 檔案與命名
- 畫面名稱、類別名稱、參考截圖的對應見「docs/design/screens/README.md」的畫面對照表；表上沒有的畫面，先停下來詢問使用者
- 測試：`app/test/screens/<畫面>_screen_test.dart`

## 畫面結構
- 畫面之間的導覽方式（分頁切換、push、對話框等）以規格為準；規格沒有寫明時，先停下來詢問使用者
- 畫面的程式寫法（結構、取得與呼叫 api、監看資料、錯誤處理、測試、與 widget 的分工）以「docs/design/畫面實作規範.md」為準
- 判斷邏輯不寫在 `State`裡，依「docs/design/開發規範.md」第 3 段「邏輯歸屬」放在`api/`或`view_data/`；呼叫 api 前檢查輸入是否為空（例如名字必填）屬於畫面的操作流程，可以寫在畫面

## 資料與錯誤
- 只 import `providers/api_providers.dart` 與用到的 api 檔（例如 `api/cat_api.dart`）；不 import `entity/`、`db/`、`api/errors/`
- `await` 之後要使用 `context`、`setState` 或 `ref` 時，先檢查 `mounted`
- 操作失敗依 `ApiException.code` 處理，提示一律用 `screens/util/snack_bar_util.dart` 的 `showSnackBarMessage` 顯示，文字照畫面文件；不顯示錯誤碼的 `message` 或 `detail`
- 畫面文件沒有寫到某個 api 錯誤碼的處理方式時，先停下來詢問使用者，不要自行決定

## 測試
- 待測畫面包在 `ProviderScope(overrides: [...], retry: (retryCount, error) => null)` 與 `MaterialApp(theme: lightTheme, home: ...)` 裡
- api 以假類別替換，寫法見「docs/design/畫面實作規範.md」第 5 段；`app/test/fakes/fake_<資源>_api.dart` 已存在就沿用，缺少的方法再補上
- 畫面文件寫到的每一種 api 結果（讀取中、讀取失敗、各錯誤碼的處理）都要有測試