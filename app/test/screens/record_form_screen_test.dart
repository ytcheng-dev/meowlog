import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/api/cat_api.dart';
import 'package:meowlog/api/symptom_record_api.dart';
import 'package:meowlog/constants/record_type.dart';
import 'package:meowlog/constants/symptom_type.dart';
import 'package:meowlog/models/cat.dart';
import 'package:meowlog/providers/api_providers.dart';
import 'package:meowlog/screens/record_form_screen.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/cat_avatar.dart';
import 'package:meowlog/widgets/date_dialog.dart';
import 'package:meowlog/widgets/load_error_view.dart';
import 'package:meowlog/widgets/record_form/symptom_form_fields.dart';
import 'package:meowlog/widgets/record_form/weight_form_fields.dart';

import '../fakes/fake_cat_api.dart';
import '../fakes/fake_symptom_record_api.dart';
import '../fakes/fake_weight_record_api.dart';

void main() {
  group('screens/record_form_screen', () {
    testAppBar();
    testLoading();
    testLoadError();
    testContent();
    testDate();
    testSymptomSave();
    testWeightSave();
    testSaving();
    testSaveError();
    testBack();
  });
}

// 日期預設今天，日期對話框的範圍也以今天計算，所有測試都固定在這一天
final DateTime _today = DateTime(2026, 12, 21);

const int _catID = 3;
const String _weightErrorMessage = '請輸入大於 0、不超過 30 公斤的重量';

Cat _cat() => Cat(catID: _catID, name: '小花', isArchived: false);

// 這個畫面用到的假 api
class Fakes {
  final FakeCatApi catApi = FakeCatApi();
  final FakeSymptomRecordApi symptomRecordApi = FakeSymptomRecordApi();
  final FakeWeightRecordApi weightRecordApi = FakeWeightRecordApi();
}

// 時間固定在 _today 的 testWidgets
void testWidgetsToday(String description, Future<void> Function(WidgetTester tester) body) {
  testWidgets(description, (tester) => withClock(Clock.fixed(_today), () => body(tester)));
}

// 從測試用的上一頁 push 待測畫面，才能驗證「回到上一頁」與回到上一頁後的 SnackBar
Future<void> pumpRecordFormScreen(WidgetTester tester, Fakes fakes, RecordType recordType) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        catApiProvider.overrideWithValue(fakes.catApi),
        symptomRecordApiProvider.overrideWithValue(fakes.symptomRecordApi),
        weightRecordApiProvider.overrideWithValue(fakes.weightRecordApi)
      ],
      retry: (retryCount, error) => null,
      child: MaterialApp(
        theme: lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => RecordFormScreen(catID: _catID, recordType: recordType))
                ),
                child: const Text('上一頁')
              )
            )
          )
        )
      )
    )
  );

  await tester.tap(find.text('上一頁'));
  await tester.pumpAndSettle();
}

// 開啟表單，並送出貓的資料
Future<void> pumpLoaded(WidgetTester tester, Fakes fakes, RecordType recordType) async {
  await pumpRecordFormScreen(tester, fakes, recordType);
  await completeCat(tester, fakes);
}

Future<void> completeCat(WidgetTester tester, Fakes fakes) async {
  fakes.catApi.viewCompleters.last.complete(_cat());
  await tester.pumpAndSettle();
}

Future<void> completeCatError(WidgetTester tester, Fakes fakes, ApiErrorCode code) async {
  fakes.catApi.viewCompleters.last.completeError(ApiException(code));
  await tester.pumpAndSettle();
}

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> tapSave(WidgetTester tester) async {
  await tapAndSettle(tester, find.byTooltip('儲存'));
}

Finder findSaveButton() => find.widgetWithIcon(IconButton, Icons.check);

Finder findDateField() => find.widgetWithText(TextField, '日期 *');

Finder findWeightField() => find.widgetWithText(TextField, '重量 *');

Finder findNoteField() => find.widgetWithText(TextField, '備註');

Finder findChip(String text) {
  return find.descendant(of: find.byType(SymptomFormFields), matching: find.widgetWithText(ChoiceChip, text));
}

Finder findDialogButton(String text) {
  return find.descendant(of: find.byType(DateDialog), matching: find.widgetWithText(TextButton, text));
}

String dateFieldText(WidgetTester tester) => tester.widget<TextField>(findDateField()).controller!.text;

bool weightFieldHasFocus(WidgetTester tester) {
  return tester.widget<EditableText>(find.descendant(of: findWeightField(), matching: find.byType(EditableText))).focusNode.hasFocus;
}

// enterText 會讓輸入框取得焦點；先移開，才能驗證「游標移到重量欄位」
Future<void> clearFocus(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump();
}

void expectSnackBar(String message) {
  expect(find.descendant(of: find.byType(SnackBar), matching: find.text(message)), findsOneWidget);
}

// 離開表單，回到上一頁，底部顯示「已儲存」
void expectSavedAndLeft() {
  expect(find.byType(RecordFormScreen), findsNothing);
  expect(find.text('上一頁'), findsOneWidget);
  expectSnackBar('已儲存');
}

void expectLoadError() {
  expect(find.byType(LoadErrorView), findsOneWidget);
  expect(findSaveButton(), findsNothing);
  expect(find.byType(CatAvatar), findsNothing);
}

void testAppBar() {
  testWidgetsToday('症狀紀錄的標題是「症狀紀錄」', (tester) async {
    await pumpLoaded(tester, Fakes(), RecordType.symptom);

    expect(find.descendant(of: find.byType(AppBar), matching: find.text('症狀紀錄')), findsOneWidget);
  });

  testWidgetsToday('體重紀錄的標題是「體重紀錄」', (tester) async {
    await pumpLoaded(tester, Fakes(), RecordType.weight);

    expect(find.descendant(of: find.byType(AppBar), matching: find.text('體重紀錄')), findsOneWidget);
  });

  testWidgetsToday('讀取完成後顯示 check（tooltip「儲存」）', (tester) async {
    await pumpLoaded(tester, Fakes(), RecordType.symptom);

    expect(findSaveButton(), findsOneWidget);
    expect(find.byTooltip('儲存'), findsOneWidget);
  });
}

void testLoading() {
  testWidgetsToday('讀取中：標題照常顯示，內容留白，沒有 check；用 catID 呼叫 view', (tester) async {
    final Fakes fakes = Fakes();
    await pumpRecordFormScreen(tester, fakes, RecordType.symptom);

    expect(fakes.catApi.viewCalls, equals([_catID]));
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('症狀紀錄')), findsOneWidget);
    expect(findSaveButton(), findsNothing);
    expect(find.byType(CatAvatar), findsNothing);
    expect(findDateField(), findsNothing);
    expect(find.byType(SymptomFormFields), findsNothing);
    expect(find.byType(LoadErrorView), findsNothing);
  });
}

void testLoadError() {
  testWidgetsToday('讀取失敗（internal）：顯示 LoadErrorView，沒有 check', (tester) async {
    final Fakes fakes = Fakes();
    await pumpRecordFormScreen(tester, fakes, RecordType.symptom);

    await completeCatError(tester, fakes, CommonErrorCode.internal);

    expectLoadError();
  });

  testWidgetsToday('讀取失敗（這隻貓不存在，invalidID）：顯示 LoadErrorView，沒有 check', (tester) async {
    final Fakes fakes = Fakes();
    await pumpRecordFormScreen(tester, fakes, RecordType.weight);

    await completeCatError(tester, fakes, CatErrorCode.invalidID);

    expectLoadError();
  });

  testWidgetsToday('按重試：再呼叫一次 view，讀取成功後顯示內容與 check', (tester) async {
    final Fakes fakes = Fakes();
    await pumpRecordFormScreen(tester, fakes, RecordType.symptom);
    await completeCatError(tester, fakes, CommonErrorCode.internal);
    expectLoadError();

    await tapAndSettle(tester, find.widgetWithText(OutlinedButton, '重試'));
    expect(fakes.catApi.viewCalls, equals([_catID, _catID]));

    await completeCat(tester, fakes);

    expect(find.byType(LoadErrorView), findsNothing);
    expect(find.text('小花'), findsOneWidget);
    expect(findSaveButton(), findsOneWidget);
  });
}

void testContent() {
  testWidgetsToday('顯示頭像與貓名', (tester) async {
    await pumpLoaded(tester, Fakes(), RecordType.symptom);

    expect(find.byType(CatAvatar), findsOneWidget);
    expect(find.text('小花'), findsOneWidget);
  });

  testWidgetsToday('日期欄位的標籤是「日期 *」，預設今天「2026/12/21」', (tester) async {
    await pumpLoaded(tester, Fakes(), RecordType.symptom);

    expect(findDateField(), findsOneWidget);
    expect(dateFieldText(tester), equals('2026/12/21'));
  });

  testWidgetsToday('症狀紀錄顯示 SymptomFormFields，沒有 WeightFormFields', (tester) async {
    await pumpLoaded(tester, Fakes(), RecordType.symptom);

    expect(find.byType(SymptomFormFields), findsOneWidget);
    expect(find.byType(WeightFormFields), findsNothing);
  });

  testWidgetsToday('體重紀錄顯示 WeightFormFields，沒有 SymptomFormFields', (tester) async {
    await pumpLoaded(tester, Fakes(), RecordType.weight);

    expect(find.byType(WeightFormFields), findsOneWidget);
    expect(find.byType(SymptomFormFields), findsNothing);
  });

  testWidgetsToday('由上到下是貓、日期、專屬的欄位', (tester) async {
    await pumpLoaded(tester, Fakes(), RecordType.weight);

    final double catBottom = tester.getBottomLeft(find.byType(CatAvatar)).dy;
    final double dateTop = tester.getTopLeft(findDateField()).dy;
    final double dateBottom = tester.getBottomLeft(findDateField()).dy;
    final double weightTop = tester.getTopLeft(findWeightField()).dy;

    expect(catBottom, lessThan(dateTop));
    expect(dateBottom, lessThan(weightTop));
  });
}

void testDate() {
  testWidgetsToday('點日期欄位：開啟日期對話框，必填（沒有「清除」），最晚的日期是今天', (tester) async {
    await pumpLoaded(tester, Fakes(), RecordType.symptom);

    await tapAndSettle(tester, findDateField());

    expect(find.byType(DateDialog), findsOneWidget);
    expect(findDialogButton('清除'), findsNothing);
    final DateDialog dialog = tester.widget<DateDialog>(find.byType(DateDialog));
    expect(dialog.isRequired, isTrue);
    expect(dialog.initialDate, equals(_today));
    expect(dialog.lastDate, equals(_today));
  });

  testWidgetsToday('選 15 日按「確定」：欄位改成 2026/12/15，儲存時用這一天', (tester) async {
    final Fakes fakes = Fakes();
    await pumpLoaded(tester, fakes, RecordType.symptom);

    await tapAndSettle(tester, findDateField());
    await tapAndSettle(tester, find.descendant(of: find.byType(CalendarDatePicker), matching: find.text('15')));
    await tapAndSettle(tester, findDialogButton('確定'));

    expect(find.byType(DateDialog), findsNothing);
    expect(dateFieldText(tester), equals('2026/12/15'));

    await tapAndSettle(tester, findChip('嘔吐'));
    await tapSave(tester);

    expect(fakes.symptomRecordApi.createCalls.single.eventDate, equals(DateTime(2026, 12, 15)));
  });

  testWidgetsToday('選 15 日後按「取消」：欄位維持今天', (tester) async {
    await pumpLoaded(tester, Fakes(), RecordType.symptom);

    await tapAndSettle(tester, findDateField());
    await tapAndSettle(tester, find.descendant(of: find.byType(CalendarDatePicker), matching: find.text('15')));
    await tapAndSettle(tester, findDialogButton('取消'));

    expect(find.byType(DateDialog), findsNothing);
    expect(dateFieldText(tester), equals('2026/12/21'));
  });
}

void testSymptomSave() {
  testWidgetsToday('沒選類型就按 check：SnackBar「請選擇類型」，不呼叫 create，留在表單', (tester) async {
    final Fakes fakes = Fakes();
    await pumpLoaded(tester, fakes, RecordType.symptom);

    await tapSave(tester);

    expectSnackBar('請選擇類型');
    expect(fakes.symptomRecordApi.createCalls, isEmpty);
    expect(find.byType(RecordFormScreen), findsOneWidget);
  });

  testWidgetsToday('選「嘔吐」、輸入備註後按 check：以 catID、今天、vomiting 與原始的備註呼叫 create', (tester) async {
    final Fakes fakes = Fakes();
    await pumpLoaded(tester, fakes, RecordType.symptom);

    await tapAndSettle(tester, findChip('嘔吐'));
    await tester.enterText(findNoteField(), '  早上吐了一次  ');
    await tester.pump();
    await tapSave(tester);

    final call = fakes.symptomRecordApi.createCalls.single;
    expect(call.catID, equals(_catID));
    expect(call.eventDate, equals(_today));
    expect(call.symptomType, equals(SymptomType.vomiting));
    expect(call.note, equals('  早上吐了一次  '));
    expect(fakes.weightRecordApi.createCalls, isEmpty);
  });

  testWidgetsToday('選「其他」、沒有備註：以 other 與空字串呼叫 create', (tester) async {
    final Fakes fakes = Fakes();
    await pumpLoaded(tester, fakes, RecordType.symptom);

    await tapAndSettle(tester, findChip('其他'));
    await tapSave(tester);

    final call = fakes.symptomRecordApi.createCalls.single;
    expect(call.symptomType, equals(SymptomType.other));
    expect(call.note, equals(''));
  });

  testWidgetsToday('儲存成功：離開表單，回到上一頁，顯示「已儲存」', (tester) async {
    final Fakes fakes = Fakes();
    await pumpLoaded(tester, fakes, RecordType.symptom);

    await tapAndSettle(tester, findChip('嘔吐'));
    await tapSave(tester);

    expectSavedAndLeft();
  });
}

void testWeightSave() {
  testWidgetsToday('重量沒填就按 check：SnackBar 提示，游標在重量欄位，不呼叫 create，留在表單', (tester) async {
    final Fakes fakes = Fakes();
    await pumpLoaded(tester, fakes, RecordType.weight);
    expect(weightFieldHasFocus(tester), isFalse);

    await tapSave(tester);

    expectSnackBar(_weightErrorMessage);
    expect(weightFieldHasFocus(tester), isTrue);
    expect(fakes.weightRecordApi.createCalls, isEmpty);
    expect(find.byType(RecordFormScreen), findsOneWidget);
  });

  for (final String text in ['0', '30.01']) {
    testWidgetsToday('重量是「$text」時按 check：SnackBar 提示，游標在重量欄位，不呼叫 create', (tester) async {
      final Fakes fakes = Fakes();
      await pumpLoaded(tester, fakes, RecordType.weight);

      await tester.enterText(findWeightField(), text);
      await clearFocus(tester);
      expect(weightFieldHasFocus(tester), isFalse);

      await tapSave(tester);

      expectSnackBar(_weightErrorMessage);
      expect(weightFieldHasFocus(tester), isTrue);
      expect(fakes.weightRecordApi.createCalls, isEmpty);
    });
  }

  testWidgetsToday('輸入「4.25」後按 check：以 catID、今天、4250 公克呼叫 create', (tester) async {
    final Fakes fakes = Fakes();
    await pumpLoaded(tester, fakes, RecordType.weight);

    await tester.enterText(findWeightField(), '4.25');
    await tester.pump();
    await tapSave(tester);

    final call = fakes.weightRecordApi.createCalls.single;
    expect(call.catID, equals(_catID));
    expect(call.eventDate, equals(_today));
    expect(call.weightInGrams, equals(4250));
    expect(fakes.symptomRecordApi.createCalls, isEmpty);
  });

  testWidgetsToday('儲存成功：離開表單，回到上一頁，顯示「已儲存」', (tester) async {
    final Fakes fakes = Fakes();
    await pumpLoaded(tester, fakes, RecordType.weight);

    await tester.enterText(findWeightField(), '4.25');
    await tester.pump();
    await tapSave(tester);

    expectSavedAndLeft();
  });
}

void testSaving() {
  testWidgetsToday('儲存中：check 停用，輸入框沒有鎖住；api 回應後離開表單', (tester) async {
    final Fakes fakes = Fakes();
    fakes.weightRecordApi.createGate = Completer<void>();
    await pumpLoaded(tester, fakes, RecordType.weight);

    await tester.enterText(findWeightField(), '4.25');
    await tester.pump();
    await tapSave(tester);

    // api 還沒回應
    expect(fakes.weightRecordApi.createCalls, hasLength(1));
    expect(tester.widget<IconButton>(findSaveButton()).onPressed, isNull);
    expect(find.byType(RecordFormScreen), findsOneWidget);

    // 輸入框不鎖：仍然可以修改
    await tester.enterText(findWeightField(), '4.3');
    await tester.pump();
    expect(tester.widget<TextField>(findWeightField()).controller!.text, equals('4.3'));

    fakes.weightRecordApi.createGate!.complete();
    await tester.pumpAndSettle();

    expectSavedAndLeft();
  });
}

void testSaveError() {
  for (final (ApiErrorCode code, String codeName) in [
    (CommonErrorCode.internal, 'internal'),
    (SymptomRecordErrorCode.catAlreadyArchived, 'catAlreadyArchived')
  ]) {
    testWidgetsToday('症狀紀錄儲存失敗（$codeName）：SnackBar「儲存失敗，請重試」，留在表單，輸入保留，check 恢復', (tester) async {
      final Fakes fakes = Fakes();
      fakes.symptomRecordApi.createError = ApiException(code);
      await pumpLoaded(tester, fakes, RecordType.symptom);

      await tapAndSettle(tester, findChip('嘔吐'));
      await tester.enterText(findNoteField(), '早上吐了一次');
      await tester.pump();
      await tapSave(tester);

      expectSnackBar('儲存失敗，請重試');
      expect(find.byType(RecordFormScreen), findsOneWidget);
      expect(tester.widget<ChoiceChip>(findChip('嘔吐')).selected, isTrue);
      expect(tester.widget<TextField>(findNoteField()).controller!.text, equals('早上吐了一次'));
      expect(tester.widget<IconButton>(findSaveButton()).onPressed, isNotNull);
    });
  }

  testWidgetsToday('體重紀錄儲存失敗（internal）：SnackBar「儲存失敗，請重試」，留在表單，輸入保留，check 恢復', (tester) async {
    final Fakes fakes = Fakes();
    fakes.weightRecordApi.createError = const ApiException(CommonErrorCode.internal);
    await pumpLoaded(tester, fakes, RecordType.weight);

    await tester.enterText(findWeightField(), '4.25');
    await tester.pump();
    await tapSave(tester);

    expectSnackBar('儲存失敗，請重試');
    expect(find.byType(RecordFormScreen), findsOneWidget);
    expect(tester.widget<TextField>(findWeightField()).controller!.text, equals('4.25'));
    expect(tester.widget<IconButton>(findSaveButton()).onPressed, isNotNull);
  });
}

void testBack() {
  testWidgetsToday('按返回箭頭：放棄輸入，回到上一頁，不呼叫 create', (tester) async {
    final Fakes fakes = Fakes();
    await pumpLoaded(tester, fakes, RecordType.symptom);

    await tapAndSettle(tester, findChip('嘔吐'));
    await tapAndSettle(tester, find.byType(BackButton));

    expect(find.byType(RecordFormScreen), findsNothing);
    expect(find.text('上一頁'), findsOneWidget);
    expect(fakes.symptomRecordApi.createCalls, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });
}
