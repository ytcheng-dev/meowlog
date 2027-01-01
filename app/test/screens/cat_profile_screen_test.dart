import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/api/cat_api.dart';
import 'package:meowlog/constants/record_type.dart';
import 'package:meowlog/models/cat.dart';
import 'package:meowlog/providers/api_providers.dart';
import 'package:meowlog/screens/cat_profile_screen.dart';
import 'package:meowlog/screens/record_form_screen.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/cat_basic_info_card.dart';
import 'package:meowlog/widgets/date_dialog.dart';
import 'package:meowlog/widgets/load_error_view.dart';
import 'package:meowlog/widgets/record_form/quick_record_sheet.dart';
import 'package:meowlog/widgets/status_banner.dart';

import '../fakes/fake_cat_api.dart';

void main() {
  group('screens/cat_profile_screen', () {
    testLoading();
    testAppBar();
    testContent();
    testEdit();
    testEditSave();
    testNavigation();
    testLoadError();
    testArchive();
    testDelete();
    testCreate();
    testQuickRecord();
  });
}

Cat activeCat() => Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3));
Cat archivedCat() => Cat(catID: 1, name: '貓A', isArchived: true, birthDate: DateTime(2021, 5, 3));

// 從測試用的上一頁 push 待測畫面，才能驗證「回到上一頁」
Future<void> pumpCatProfileScreen(WidgetTester tester, FakeCatApi api, {required Widget screen}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [catApiProvider.overrideWithValue(api)],
      retry: (retryCount, error) => null,
      child: MaterialApp(
        theme: lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen)),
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

Future<void> emitCat(WidgetTester tester, FakeCatApi api, Cat cat) async {
  api.viewControllers.last.add(cat);
  await tester.pumpAndSettle();
}

Future<void> emitError(WidgetTester tester, FakeCatApi api, ApiErrorCode code) async {
  api.viewControllers.last.addError(ApiException(code));
  await tester.pumpAndSettle();
}

Future<void> openMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip('更多選項'));
  await tester.pumpAndSettle();
}

Future<void> selectMenuItem(WidgetTester tester, String label) async {
  await openMenu(tester);
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Finder findDialogButton(String label) {
  return find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(TextButton, label));
}

// 以標籤找到卡片裡的欄位；標籤不符（例如多了「 *」）就找不到
Finder findField(String label) {
  return find.byWidgetPredicate((widget) => widget is TextField && widget.decoration?.labelText == label);
}

String fieldText(WidgetTester tester, String label) {
  return tester.widget<TextField>(findField(label)).controller!.text;
}

// 畫面傳給卡片的 nameFocusNode
FocusNode nameFocusNode(WidgetTester tester) {
  return tester.widget<TextField>(findField('名字 *')).focusNode!;
}

Finder findCardButton(IconData icon) {
  return find.descendant(of: find.byType(CatBasicInfoCard), matching: find.widgetWithIcon(IconButton, icon));
}

bool isCardButtonEnabled(WidgetTester tester, IconData icon) {
  return tester.widget<IconButton>(findCardButton(icon)).onPressed != null;
}

Future<void> tapEdit(WidgetTester tester) async {
  await tester.tap(find.byTooltip('編輯'));
  await tester.pumpAndSettle();
}

Future<void> tapSave(WidgetTester tester) async {
  await tester.tap(find.byTooltip('儲存'));
  await tester.pumpAndSettle();
}

Future<void> tapClose(WidgetTester tester) async {
  await tester.tap(find.byTooltip('取消'));
  await tester.pumpAndSettle();
}

// enterText 會讓名字欄位取得焦點；先移開，才能驗證「游標移到名字欄位」
Future<void> clearFocus(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump();
}

Future<void> openDateDialog(WidgetTester tester) async {
  await tester.tap(findField('生日／領養日'));
  await tester.pumpAndSettle();
}

Future<void> tapDateDialogButton(WidgetTester tester, String text) async {
  await tester.tap(find.descendant(of: find.byType(DateDialog), matching: find.widgetWithText(TextButton, text)));
  await tester.pumpAndSettle();
}

// 開啟日期對話框，點目前月份的某一天，再按「確定」
Future<void> pickDay(WidgetTester tester, String day) async {
  await openDateDialog(tester);
  await tester.tap(find.descendant(of: find.byType(CalendarDatePicker), matching: find.text(day)));
  await tester.pumpAndSettle();
  await tapDateDialogButton(tester, '確定');
}

void expectViewMode() {
  expect(findField('名字'), findsOneWidget);
  expect(findCardButton(Icons.edit), findsOneWidget);
  expect(findCardButton(Icons.close), findsNothing);
  expect(findCardButton(Icons.check), findsNothing);
}

void expectEditMode() {
  expect(findField('名字 *'), findsOneWidget);
  expect(findCardButton(Icons.edit), findsNothing);
  expect(findCardButton(Icons.close), findsOneWidget);
  expect(findCardButton(Icons.check), findsOneWidget);
}

void expectTitle(String title) {
  expect(find.descendant(of: find.byType(AppBar), matching: find.text(title)), findsOneWidget);
}

void expectOnProfileScreen() {
  expect(find.byType(CatProfileScreen), findsOneWidget);
}

void expectBackToPreviousPage() {
  expect(find.byType(CatProfileScreen), findsNothing);
  expect(find.text('上一頁'), findsOneWidget);
}

void testLoading() {
  testWidgets('以 catID 呼叫 watchView', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));

    expect(api.watchViewCalls, equals([1]));
  });

  testWidgets('讀取中：標題列照常顯示，內容區留白，不顯示 more_vert', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));

    expect(find.descendant(of: find.byType(AppBar), matching: find.text('詳細資訊')), findsOneWidget);
    expect(find.byType(CatBasicInfoCard), findsNothing);
    expect(find.byType(LoadErrorView), findsNothing);
    expect(find.byTooltip('更多選項'), findsNothing);
  });
}

void testAppBar() {
  testWidgets('標題為「詳細資訊」，有資料時顯示 more_vert（tooltip「更多選項」）', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    expect(find.descendant(of: find.byType(AppBar), matching: find.text('詳細資訊')), findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.byIcon(Icons.more_vert)), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsOneWidget);
  });

  testWidgets('未封存的貓：選單為「封存」「刪除」', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    await openMenu(tester);

    expect(find.text('封存'), findsOneWidget);
    expect(find.text('取消封存'), findsNothing);
    expect(find.text('刪除'), findsOneWidget);
  });

  testWidgets('已封存的貓：選單為「取消封存」「刪除」', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, archivedCat());

    await openMenu(tester);

    expect(find.text('取消封存'), findsOneWidget);
    expect(find.text('封存'), findsNothing);
    expect(find.text('刪除'), findsOneWidget);
  });
}

void testContent() {
  testWidgets('未封存：顯示基本資料卡片，不顯示提示條', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    expect(find.byType(CatBasicInfoCard), findsOneWidget);
    expect(find.byType(StatusBanner), findsNothing);
  });

  testWidgets('已封存：顯示 inventory_2 與「已封存，不會出現在總覽」提示條', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, archivedCat());

    expect(find.byType(CatBasicInfoCard), findsOneWidget);
    expect(find.widgetWithText(StatusBanner, '已封存，不會出現在總覽'), findsOneWidget);
    expect(find.descendant(of: find.byType(StatusBanner), matching: find.byIcon(Icons.inventory_2)), findsOneWidget);
  });

  testWidgets('監看到的資料變動時，提示條跟著切換', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));

    await emitCat(tester, api, activeCat());
    expect(find.byType(StatusBanner), findsNothing);

    await emitCat(tester, api, archivedCat());
    expect(find.byType(StatusBanner), findsOneWidget);

    await emitCat(tester, api, activeCat());
    expect(find.byType(StatusBanner), findsNothing);
  });
}

void testEdit() {
  testWidgets('按 edit：名字標籤變成「名字 *」，出現 close 與 check，隱藏 more_vert，標題仍是「詳細資訊」', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    expectViewMode();
    expect(find.byTooltip('更多選項'), findsOneWidget);

    await tapEdit(tester);

    expectEditMode();
    expect(findField('名字'), findsNothing);
    expect(fieldText(tester, '名字 *'), equals('貓A'));
    expect(fieldText(tester, '生日／領養日'), equals('2021/05/03'));
    expect(find.byTooltip('更多選項'), findsNothing);
    expectTitle('詳細資訊');
  });

  testWidgets('已封存的貓按 edit：提示條仍然顯示', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, archivedCat());

    expect(find.byType(StatusBanner), findsOneWidget);

    await tapEdit(tester);

    expectEditMode();
    expect(find.byType(StatusBanner), findsOneWidget);
  });

  testWidgets('編輯中監看到新資料：不覆蓋輸入內容；按 close 後還原成最新的資料', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    await tapEdit(tester);

    await tester.enterText(findField('名字 *'), '貓C');
    await tester.pump();

    expect(fieldText(tester, '名字 *'), equals('貓C'));

    await emitCat(tester, api, Cat(catID: 1, name: '貓B', isArchived: false, birthDate: DateTime(2022, 1, 9)));

    expectEditMode();
    expect(fieldText(tester, '名字 *'), equals('貓C'));
    expect(fieldText(tester, '生日／領養日'), equals('2021/05/03'));

    await tapClose(tester);

    expectViewMode();
    expect(fieldText(tester, '名字'), equals('貓B'));
    expect(fieldText(tester, '生日／領養日'), equals('2022/01/09'));
  });

  testWidgets('按 close：回到檢視模式，more_vert 重新出現，名字欄位失去焦點', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    await tapEdit(tester);

    await tester.enterText(findField('名字 *'), '貓C');
    await tester.pump();
    final FocusNode focusNode = nameFocusNode(tester);

    expect(focusNode.hasFocus, isTrue);

    await tapClose(tester);

    expectViewMode();
    expect(fieldText(tester, '名字'), equals('貓A'));
    expect(find.byTooltip('更多選項'), findsOneWidget);
    expect(focusNode.hasFocus, isFalse);
    expect(api.updateCalls, isEmpty);
  });

  testWidgets('編輯中監看讀取失敗：顯示 LoadErrorView；按「重試」拿到資料後仍是編輯模式，欄位顯示最新的資料', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    await tapEdit(tester);

    await tester.enterText(findField('名字 *'), '貓C');
    await tester.pump();

    await emitError(tester, api, CommonErrorCode.internal);

    expect(find.byType(LoadErrorView), findsOneWidget);
    expect(find.byType(CatBasicInfoCard), findsNothing);
    expect(find.byTooltip('更多選項'), findsNothing);

    await tester.tap(find.widgetWithText(OutlinedButton, '重試'));
    await tester.pumpAndSettle();

    expect(api.watchViewCalls, equals([1, 1]));

    await emitCat(tester, api, Cat(catID: 1, name: '貓B', isArchived: false, birthDate: DateTime(2022, 1, 9)));

    expect(find.byType(LoadErrorView), findsNothing);
    expectEditMode();
    expect(fieldText(tester, '名字 *'), equals('貓B'));
    expect(fieldText(tester, '生日／領養日'), equals('2022/01/09'));
    expect(find.byTooltip('更多選項'), findsNothing);
  });

  testWidgets('編輯模式按返回：回到上一頁，不呼叫 update', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    await tapEdit(tester);

    await tester.enterText(findField('名字 *'), '貓C');
    await tester.pump();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expectBackToPreviousPage();
    expect(api.updateCalls, isEmpty);
  });
}

void testEditSave() {
  testWidgets('按 check：以 catID、名字的原始文字與目前的日期呼叫 update', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    await tapEdit(tester);

    await tester.enterText(findField('名字 *'), '  貓B  ');
    await tapSave(tester);

    expect(
      api.updateCalls,
      equals([(catID: 1, name: '  貓B  ', birthDate: DateTime(2021, 5, 3), clearBirthDate: false)])
    );
  });

  testWidgets('清除日期後按 check：birthDate 為 null，clearBirthDate 為 true', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    await tapEdit(tester);

    await openDateDialog(tester);
    await tapDateDialogButton(tester, '清除');

    expect(fieldText(tester, '生日／領養日'), isEmpty);

    await tapSave(tester);

    expect(
      api.updateCalls,
      equals([(catID: 1, name: '貓A', birthDate: null, clearBirthDate: true)])
    );
  });

  testWidgets('儲存成功，先切回檢視、新資料才到：每一步都顯示存入的值', (tester) async {
    final Completer<void> gate = Completer<void>();
    final FakeCatApi api = FakeCatApi()..updateGate = gate;
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    await tapEdit(tester);

    await tester.enterText(findField('名字 *'), '  貓B  ');
    await pickDay(tester, '15');
    await tapSave(tester);

    // update 還沒回應
    expect(api.updateCalls.length, equals(1));
    expectEditMode();

    // 切回檢視；監看到的資料仍是貓A
    gate.complete();
    await tester.pumpAndSettle();

    expectViewMode();
    expect(fieldText(tester, '名字'), equals('貓B'));
    expect(fieldText(tester, '生日／領養日'), equals('2021/05/15'));

    // 新資料才到
    await emitCat(tester, api, Cat(catID: 1, name: '貓B', isArchived: false, birthDate: DateTime(2021, 5, 15)));

    expectViewMode();
    expect(fieldText(tester, '名字'), equals('貓B'));
    expect(fieldText(tester, '生日／領養日'), equals('2021/05/15'));
  });

  testWidgets('儲存成功，新資料先到、再切回檢視：每一步都顯示存入的值', (tester) async {
    final Completer<void> gate = Completer<void>();
    final FakeCatApi api = FakeCatApi()..updateGate = gate;
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    await tapEdit(tester);

    await tester.enterText(findField('名字 *'), '  貓B  ');
    await pickDay(tester, '15');
    await tapSave(tester);

    expect(api.updateCalls.length, equals(1));

    // 新資料先到；仍在編輯模式，不覆蓋輸入內容
    await emitCat(tester, api, Cat(catID: 1, name: '貓B', isArchived: false, birthDate: DateTime(2021, 5, 15)));

    expectEditMode();
    expect(fieldText(tester, '名字 *'), equals('  貓B  '));
    expect(fieldText(tester, '生日／領養日'), equals('2021/05/15'));

    // 再切回檢視
    gate.complete();
    await tester.pumpAndSettle();

    expectViewMode();
    expect(fieldText(tester, '名字'), equals('貓B'));
    expect(fieldText(tester, '生日／領養日'), equals('2021/05/15'));
  });

  testWidgets('儲存成功：回到檢視模式，more_vert 重新出現，名字欄位失去焦點', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    await tapEdit(tester);

    await tester.enterText(findField('名字 *'), '貓B');
    await tester.pump();
    final FocusNode focusNode = nameFocusNode(tester);

    expect(focusNode.hasFocus, isTrue);

    await tapSave(tester);

    expectViewMode();
    expect(find.byTooltip('更多選項'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(focusNode.hasFocus, isFalse);
  });

  testWidgets('儲存成功後再按 edit：check、close 可以按', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    await tapEdit(tester);

    await tester.enterText(findField('名字 *'), '貓B');
    await tapSave(tester);

    expectViewMode();

    await tapEdit(tester);

    expectEditMode();
    expect(isCardButtonEnabled(tester, Icons.check), isTrue);
    expect(isCardButtonEnabled(tester, Icons.close), isTrue);
  });

  testWidgets('名字只輸入空白：顯示「請輸入名字」，名字欄位取得焦點，不呼叫 update，留在編輯模式', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    await tapEdit(tester);

    await tester.enterText(findField('名字 *'), '   ');
    await clearFocus(tester);

    expect(nameFocusNode(tester).hasFocus, isFalse);

    await tapSave(tester);

    expect(find.widgetWithText(SnackBar, '請輸入名字'), findsOneWidget);
    expect(nameFocusNode(tester).hasFocus, isTrue);
    expect(api.updateCalls, isEmpty);
    expectEditMode();
  });

  testWidgets('儲存中：check、close 不能按，再點也不會重複呼叫 update；失敗回應後恢復', (tester) async {
    final Completer<void> gate = Completer<void>();
    final FakeCatApi api = FakeCatApi()..updateGate = gate;
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    await tapEdit(tester);

    expect(isCardButtonEnabled(tester, Icons.check), isTrue);
    expect(isCardButtonEnabled(tester, Icons.close), isTrue);

    await tester.enterText(findField('名字 *'), '貓B');
    await tapSave(tester);

    expect(isCardButtonEnabled(tester, Icons.check), isFalse);
    expect(isCardButtonEnabled(tester, Icons.close), isFalse);

    await tapSave(tester);
    await tapClose(tester);

    expect(api.updateCalls.length, equals(1));
    expectEditMode();

    api.updateError = const ApiException(CommonErrorCode.internal);
    gate.complete();
    await tester.pumpAndSettle();

    expect(isCardButtonEnabled(tester, Icons.check), isTrue);
    expect(isCardButtonEnabled(tester, Icons.close), isTrue);
  });

  testWidgets('儲存失敗（internal）：顯示「儲存失敗，請重試」，保留輸入內容，留在編輯模式', (tester) async {
    final FakeCatApi api = FakeCatApi()..updateError = const ApiException(CommonErrorCode.internal);
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    await tapEdit(tester);

    await tester.enterText(findField('名字 *'), '貓B');
    await openDateDialog(tester);
    await tapDateDialogButton(tester, '清除');
    await tapSave(tester);

    expect(api.updateCalls.length, equals(1));
    expect(find.widgetWithText(SnackBar, '儲存失敗，請重試'), findsOneWidget);
    expectEditMode();
    expect(fieldText(tester, '名字 *'), equals('貓B'));
    expect(fieldText(tester, '生日／領養日'), isEmpty);
    expectOnProfileScreen();
  });

  testWidgets('儲存中按返回離開這一頁，之後 update 才回應：不發生錯誤', (tester) async {
    final Completer<void> gate = Completer<void>();
    final FakeCatApi api = FakeCatApi()..updateGate = gate;
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    await tapEdit(tester);

    await tester.enterText(findField('名字 *'), '貓B');
    await tapSave(tester);

    expect(api.updateCalls.length, equals(1));

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expectBackToPreviousPage();

    gate.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expectBackToPreviousPage();
  });

  testWidgets('儲存中按返回離開這一頁，之後 update 才回應失敗：不發生錯誤', (tester) async {
    final Completer<void> gate = Completer<void>();
    final FakeCatApi api = FakeCatApi()..updateGate = gate;
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    await tapEdit(tester);

    await tester.enterText(findField('名字 *'), '貓B');
    await tapSave(tester);

    expect(api.updateCalls.length, equals(1));

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expectBackToPreviousPage();

    api.updateError = const ApiException(CommonErrorCode.internal);
    gate.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(SnackBar), findsNothing);
    expectBackToPreviousPage();
  });
}

void testNavigation() {
  testWidgets('按返回回到上一頁', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    expectOnProfileScreen();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expectBackToPreviousPage();
  });
}

void testLoadError() {
  testWidgets('讀取失敗：顯示 LoadErrorView，不顯示 more_vert', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitError(tester, api, CommonErrorCode.internal);

    expect(find.byType(LoadErrorView), findsOneWidget);
    expect(find.byType(CatBasicInfoCard), findsNothing);
    expect(find.byTooltip('更多選項'), findsNothing);
  });

  testWidgets('讀取失敗後不自動重試；按「重試」才重新訂閱', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitError(tester, api, CommonErrorCode.internal);

    expect(find.byType(LoadErrorView), findsOneWidget);
    expect(api.watchViewCalls.length, equals(1));

    await tester.pump(const Duration(seconds: 1));
    expect(api.watchViewCalls.length, equals(1));

    await tester.tap(find.widgetWithText(OutlinedButton, '重試'));
    await tester.pumpAndSettle();
    expect(api.watchViewCalls.length, equals(2));

    await emitCat(tester, api, activeCat());
    expect(find.byType(LoadErrorView), findsNothing);
    expect(find.byType(CatBasicInfoCard), findsOneWidget);
  });

  testWidgets('invalidID 而有上一筆資料：繼續顯示上一筆，照常顯示 more_vert', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    expect(find.byType(CatBasicInfoCard), findsOneWidget);

    await emitError(tester, api, CatErrorCode.invalidID);

    expect(find.byType(LoadErrorView), findsNothing);
    expect(find.byType(CatBasicInfoCard), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsOneWidget);
  });

  testWidgets('invalidID 而沒有上一筆資料：顯示 LoadErrorView', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitError(tester, api, CatErrorCode.invalidID);

    expect(find.byType(LoadErrorView), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsNothing);
  });

  testWidgets('invalidID 以外的錯誤，即使有上一筆資料也顯示 LoadErrorView', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    expect(find.byType(CatBasicInfoCard), findsOneWidget);

    await emitError(tester, api, CommonErrorCode.internal);

    expect(find.byType(LoadErrorView), findsOneWidget);
    expect(find.byType(CatBasicInfoCard), findsNothing);
    expect(find.byTooltip('更多選項'), findsNothing);
  });
}

void testArchive() {
  testWidgets('按「封存」：以 isArchived: true 呼叫 setArchived，不顯示提示，留在這一頁', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    await selectMenuItem(tester, '封存');

    expect(api.setArchivedCalls, equals([(catID: 1, isArchived: true)]));
    expect(find.byType(SnackBar), findsNothing);
    expectOnProfileScreen();
  });

  testWidgets('按「取消封存」：以 isArchived: false 呼叫 setArchived', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, archivedCat());

    await selectMenuItem(tester, '取消封存');

    expect(api.setArchivedCalls, equals([(catID: 1, isArchived: false)]));
    expect(find.byType(SnackBar), findsNothing);
    expectOnProfileScreen();
  });

  testWidgets('封存後依監看到的資料切換提示條與選單', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    await selectMenuItem(tester, '封存');
    expect(find.byType(StatusBanner), findsNothing);

    await emitCat(tester, api, archivedCat());
    expect(find.byType(StatusBanner), findsOneWidget);

    await openMenu(tester);
    expect(find.text('取消封存'), findsOneWidget);
    expect(find.text('封存'), findsNothing);
  });

  testWidgets('封存失敗（internal）：顯示「封存失敗，請重試」', (tester) async {
    final FakeCatApi api = FakeCatApi()..setArchivedError = const ApiException(CommonErrorCode.internal);
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    await selectMenuItem(tester, '封存');

    expect(find.widgetWithText(SnackBar, '封存失敗，請重試'), findsOneWidget);
    expectOnProfileScreen();
  });

  testWidgets('封存失敗（invalidID）：顯示「封存失敗，請重試」', (tester) async {
    final FakeCatApi api = FakeCatApi()..setArchivedError = const ApiException(CatErrorCode.invalidID);
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    await selectMenuItem(tester, '封存');

    expect(find.widgetWithText(SnackBar, '封存失敗，請重試'), findsOneWidget);
    expectOnProfileScreen();
  });

  testWidgets('取消封存失敗（internal）：顯示「取消封存失敗，請重試」', (tester) async {
    final FakeCatApi api = FakeCatApi()..setArchivedError = const ApiException(CommonErrorCode.internal);
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, archivedCat());

    await selectMenuItem(tester, '取消封存');

    expect(find.widgetWithText(SnackBar, '取消封存失敗，請重試'), findsOneWidget);
    expectOnProfileScreen();
  });

  testWidgets('取消封存失敗（invalidID）：顯示「取消封存失敗，請重試」', (tester) async {
    final FakeCatApi api = FakeCatApi()..setArchivedError = const ApiException(CatErrorCode.invalidID);
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, archivedCat());

    await selectMenuItem(tester, '取消封存');

    expect(find.widgetWithText(SnackBar, '取消封存失敗，請重試'), findsOneWidget);
    expectOnProfileScreen();
  });

  testWidgets('封存收到 alreadyArchived：當作成功，不顯示提示', (tester) async {
    final FakeCatApi api = FakeCatApi()..setArchivedError = const ApiException(CatErrorCode.alreadyArchived);
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    await selectMenuItem(tester, '封存');

    expect(api.setArchivedCalls.length, equals(1));
    expect(find.byType(SnackBar), findsNothing);
    expectOnProfileScreen();
  });

  testWidgets('取消封存收到 notArchived：當作成功，不顯示提示', (tester) async {
    final FakeCatApi api = FakeCatApi()..setArchivedError = const ApiException(CatErrorCode.notArchived);
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, archivedCat());

    await selectMenuItem(tester, '取消封存');

    expect(api.setArchivedCalls.length, equals(1));
    expect(find.byType(SnackBar), findsNothing);
    expectOnProfileScreen();
  });
}

void testDelete() {
  testWidgets('未封存的貓：確認對話框的標題、內文與按鈕', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    await selectMenuItem(tester, '刪除');

    expect(find.descendant(of: find.byType(AlertDialog), matching: find.text('刪除貓A')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('會一併刪除貓A的所有紀錄，刪除後無法復原。如果只是不再記錄，可以改用封存。')
      ),
      findsOneWidget
    );
    expect(findDialogButton('取消'), findsOneWidget);
    expect(findDialogButton('刪除'), findsOneWidget);
    expect(api.deleteCalls, isEmpty);
  });

  testWidgets('已封存的貓：確認對話框的內文不提封存', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, archivedCat());

    await selectMenuItem(tester, '刪除');

    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('會一併刪除貓A的所有紀錄，刪除後無法復原。')
      ),
      findsOneWidget
    );
  });

  testWidgets('按「取消」：關閉對話框，不呼叫 delete，留在這一頁', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    await selectMenuItem(tester, '刪除');
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(findDialogButton('取消'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(api.deleteCalls, isEmpty);
    expectOnProfileScreen();
  });

  testWidgets('刪除成功：以 catID 呼叫 delete，回到上一頁', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    await selectMenuItem(tester, '刪除');
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(findDialogButton('刪除'));
    await tester.pumpAndSettle();

    expect(api.deleteCalls, equals([1]));
    expectBackToPreviousPage();
  });

  testWidgets('刪除收到 invalidID：當作成功，回到上一頁', (tester) async {
    final FakeCatApi api = FakeCatApi()..deleteError = const ApiException(CatErrorCode.invalidID);
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    await selectMenuItem(tester, '刪除');
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(findDialogButton('刪除'));
    await tester.pumpAndSettle();

    expect(api.deleteCalls, equals([1]));
    expect(find.byType(SnackBar), findsNothing);
    expectBackToPreviousPage();
  });

  testWidgets('刪除失敗（internal）：顯示「刪除失敗，請重試」，留在這一頁', (tester) async {
    final FakeCatApi api = FakeCatApi()..deleteError = const ApiException(CommonErrorCode.internal);
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    await selectMenuItem(tester, '刪除');
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(findDialogButton('刪除'));
    await tester.pumpAndSettle();

    expect(api.deleteCalls, equals([1]));
    expect(find.widgetWithText(SnackBar, '刪除失敗，請重試'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expectOnProfileScreen();
  });
}

void testCreate() {
  testWidgets('create()：標題「新增貓咪」，欄位是空的，只有 check，不顯示 more_vert，不呼叫 watchView', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.create());

    expectTitle('新增貓咪');
    expect(find.byType(CatBasicInfoCard), findsOneWidget);
    expect(fieldText(tester, '名字 *'), isEmpty);
    expect(fieldText(tester, '生日／領養日'), isEmpty);
    expect(findCardButton(Icons.check), findsOneWidget);
    expect(findCardButton(Icons.close), findsNothing);
    expect(findCardButton(Icons.edit), findsNothing);
    expect(find.byTooltip('更多選項'), findsNothing);
    expect(api.watchViewCalls, isEmpty);
  });

  testWidgets('新增模式按返回：回到上一頁，不呼叫 create', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.create());

    await tester.enterText(findField('名字 *'), '貓D');
    await tester.pump();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expectBackToPreviousPage();
    expect(api.createCalls, isEmpty);
  });

  testWidgets('名字沒填就按 check：顯示「請輸入名字」，名字欄位取得焦點，不呼叫 create', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.create());

    expect(nameFocusNode(tester).hasFocus, isFalse);

    await tapSave(tester);

    expect(find.widgetWithText(SnackBar, '請輸入名字'), findsOneWidget);
    expect(nameFocusNode(tester).hasFocus, isTrue);
    expect(api.createCalls, isEmpty);
    expectTitle('新增貓咪');
  });

  testWidgets('名字只輸入空白：視為沒填，顯示「請輸入名字」，名字欄位取得焦點，不呼叫 create', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.create());

    await tester.enterText(findField('名字 *'), '   ');
    await clearFocus(tester);

    expect(nameFocusNode(tester).hasFocus, isFalse);

    await tapSave(tester);

    expect(find.widgetWithText(SnackBar, '請輸入名字'), findsOneWidget);
    expect(nameFocusNode(tester).hasFocus, isTrue);
    expect(api.createCalls, isEmpty);
    expectTitle('新增貓咪');
  });

  testWidgets('按 check：以名字的原始文字與選好的日期呼叫 create', (tester) async {
    await withClock(Clock.fixed(DateTime(2024, 3, 10)), () async {
      final FakeCatApi api = FakeCatApi();
      await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.create());

      await tester.enterText(findField('名字 *'), '  貓D  ');
      await pickDay(tester, '15');

      expect(fieldText(tester, '生日／領養日'), equals('2024/03/15'));

      await tapSave(tester);

      expect(api.createCalls, equals([(name: '  貓D  ', birthDate: DateTime(2024, 3, 15))]));
    });
  });

  testWidgets('儲存中：check 不能按，再點也不會重複呼叫 create；失敗回應後恢復', (tester) async {
    final Completer<void> gate = Completer<void>();
    final FakeCatApi api = FakeCatApi()..createGate = gate;
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.create());

    expect(isCardButtonEnabled(tester, Icons.check), isTrue);

    await tester.enterText(findField('名字 *'), '貓D');
    await tapSave(tester);

    expect(isCardButtonEnabled(tester, Icons.check), isFalse);

    await tapSave(tester);

    expect(api.createCalls.length, equals(1));
    expectTitle('新增貓咪');

    api.createError = const ApiException(CommonErrorCode.internal);
    gate.complete();
    await tester.pumpAndSettle();

    expect(isCardButtonEnabled(tester, Icons.check), isTrue);
  });

  testWidgets('儲存失敗（internal）：顯示「儲存失敗，請重試」，保留輸入內容，留在新增模式', (tester) async {
    final FakeCatApi api = FakeCatApi()..createError = const ApiException(CommonErrorCode.internal);
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.create());

    await tester.enterText(findField('名字 *'), '貓D');
    await tapSave(tester);

    expect(api.createCalls.length, equals(1));
    expect(find.widgetWithText(SnackBar, '儲存失敗，請重試'), findsOneWidget);
    expectTitle('新增貓咪');
    expect(fieldText(tester, '名字 *'), equals('貓D'));
    expect(findCardButton(Icons.check), findsOneWidget);
    expect(api.watchViewCalls, isEmpty);
    expectOnProfileScreen();
  });

  testWidgets('新增成功：標題變成「詳細資訊」，監看新的 catID；資料送到後顯示檢視模式與 more_vert', (tester) async {
    final FakeCatApi api = FakeCatApi()..createResult = 5;
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.create());

    await tester.enterText(findField('名字 *'), '貓D');
    await tester.pump();
    final FocusNode focusNode = nameFocusNode(tester);

    expect(focusNode.hasFocus, isTrue);

    await tapSave(tester);

    // 資料到之前：讀取中，內容區留白
    expectTitle('詳細資訊');
    expect(api.watchViewCalls, equals([5]));
    expect(find.byType(CatBasicInfoCard), findsNothing);
    expect(find.byTooltip('更多選項'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(focusNode.hasFocus, isFalse);

    await emitCat(tester, api, Cat(catID: 5, name: '貓D', isArchived: false));

    expectViewMode();
    expect(fieldText(tester, '名字'), equals('貓D'));
    expect(fieldText(tester, '生日／領養日'), equals('—'));
    expect(find.byTooltip('更多選項'), findsOneWidget);
    expectOnProfileScreen();
  });
}

const double _quickRecordPaddingBottom = Spacing.lg + 56 + Spacing.lg;

Finder findQuickRecordButton() => find.widgetWithIcon(FloatingActionButton, Icons.add);

Future<void> openQuickRecordSheet(WidgetTester tester) async {
  await tester.tap(findQuickRecordButton());
  await tester.pumpAndSettle();
}

Future<void> selectRecordType(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(QuickRecordSheet), matching: find.text(label)));
  await tester.pumpAndSettle();
}

// 內容區 ListView 的下方邊距
double contentPaddingBottom(WidgetTester tester) {
  final ListView listView = tester.widget<ListView>(
    find.descendant(of: find.byType(CatProfileScreen), matching: find.byType(ListView))
  );
  return (listView.padding! as EdgeInsets).bottom;
}

// 模擬系統導覽列的底部 inset（邏輯像素）
void setBottomInset(WidgetTester tester, double bottom) {
  final double ratio = tester.view.devicePixelRatio;
  tester.view.viewPadding = FakeViewPadding(bottom: bottom * ratio);
  tester.view.padding = FakeViewPadding(bottom: bottom * ratio);
  addTearDown(tester.view.reset);
}

void testQuickRecord() {
  testWidgets('檢視模式、未封存：顯示「＋」（tooltip「快速記錄」、圓形、add），位在畫面水平中間', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    expect(findQuickRecordButton(), findsOneWidget);
    expect(find.byTooltip('快速記錄'), findsOneWidget);

    final FloatingActionButton button = tester.widget<FloatingActionButton>(findQuickRecordButton());
    expect(button.shape, isA<CircleBorder>());
    expect(tester.getCenter(findQuickRecordButton()).dx, equals(tester.getCenter(find.byType(CatProfileScreen)).dx));
  });

  testWidgets('讀取中：不顯示「＋」', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));

    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('讀取失敗：不顯示「＋」', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitError(tester, api, CommonErrorCode.internal);

    expect(find.byType(LoadErrorView), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('已封存：不顯示「＋」', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, archivedCat());

    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('監看到封存狀態改變：封存後隱藏「＋」，取消封存後再出現', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    expect(findQuickRecordButton(), findsOneWidget);

    await emitCat(tester, api, archivedCat());
    expect(find.byType(FloatingActionButton), findsNothing);

    await emitCat(tester, api, activeCat());
    expect(findQuickRecordButton(), findsOneWidget);
  });

  testWidgets('按 edit：隱藏「＋」；按 close 回到檢視模式後再出現', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    expect(findQuickRecordButton(), findsOneWidget);

    await tapEdit(tester);
    expectEditMode();
    expect(find.byType(FloatingActionButton), findsNothing);

    await tapClose(tester);
    expectViewMode();
    expect(findQuickRecordButton(), findsOneWidget);
  });

  testWidgets('新增模式：不顯示「＋」；新增成功、收到資料後出現', (tester) async {
    final FakeCatApi api = FakeCatApi()..createResult = 5;
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.create());
    expect(find.byType(FloatingActionButton), findsNothing);

    await tester.enterText(findField('名字 *'), '貓D');
    await tapSave(tester);

    // 資料到之前：讀取中
    expect(find.byType(CatBasicInfoCard), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);

    await emitCat(tester, api, Cat(catID: 5, name: '貓D', isArchived: false));
    expectViewMode();
    expect(findQuickRecordButton(), findsOneWidget);
  });

  testWidgets('invalidID 而有上一筆資料：照常顯示「＋」', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    expect(findQuickRecordButton(), findsOneWidget);

    await emitError(tester, api, CatErrorCode.invalidID);

    expect(find.byType(CatBasicInfoCard), findsOneWidget);
    expect(findQuickRecordButton(), findsOneWidget);
  });

  testWidgets('按「＋」：開啟快速記錄選單，有「症狀」「體重」', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());
    expect(find.byType(QuickRecordSheet), findsNothing);

    await openQuickRecordSheet(tester);

    expect(find.byType(QuickRecordSheet), findsOneWidget);
    expect(find.descendant(of: find.byType(QuickRecordSheet), matching: find.text('症狀')), findsOneWidget);
    expect(find.descendant(of: find.byType(QuickRecordSheet), matching: find.text('體重')), findsOneWidget);
  });

  for (final (String label, RecordType recordType) in [('症狀', RecordType.symptom), ('體重', RecordType.weight)]) {
    testWidgets('選單點「$label」：關閉選單，push 紀錄表單，帶入這隻貓與 ${recordType.name}', (tester) async {
      final FakeCatApi api = FakeCatApi();
      await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
      await emitCat(tester, api, activeCat());

      await openQuickRecordSheet(tester);
      expect(find.byType(QuickRecordSheet), findsOneWidget);
      expect(find.byType(RecordFormScreen), findsNothing);

      await selectRecordType(tester, label);

      expect(find.byType(QuickRecordSheet), findsNothing);
      final RecordFormScreen screen = tester.widget<RecordFormScreen>(find.byType(RecordFormScreen));
      expect(screen.catID, equals(1));
      expect(screen.recordType, equals(recordType));
    });
  }

  testWidgets('點選單外面關閉：不開紀錄表單，留在這一頁', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    await openQuickRecordSheet(tester);
    expect(find.byType(QuickRecordSheet), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.byType(QuickRecordSheet), findsNothing);
    expect(find.byType(RecordFormScreen), findsNothing);
    expectOnProfileScreen();
    expectViewMode();
  });

  testWidgets('按返回鍵關閉選單：不開紀錄表單，留在這一頁', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    await openQuickRecordSheet(tester);
    expect(find.byType(QuickRecordSheet), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(QuickRecordSheet), findsNothing);
    expect(find.byType(RecordFormScreen), findsNothing);
    expectOnProfileScreen();
    expectViewMode();
  });

  testWidgets('從紀錄表單按返回：回到這一頁，維持檢視模式，「＋」仍在', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    await openQuickRecordSheet(tester);
    await selectRecordType(tester, '體重');
    expect(find.byType(RecordFormScreen), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.byType(RecordFormScreen), findsNothing);
    expectOnProfileScreen();
    expectViewMode();
    expect(findQuickRecordButton(), findsOneWidget);
  });

  testWidgets('顯示「＋」時：內容下方邊距為 lg + 56 + lg', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    expect(contentPaddingBottom(tester), equals(_quickRecordPaddingBottom));
  });

  testWidgets('已封存時：內容下方邊距為 xxl', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, archivedCat());

    expect(contentPaddingBottom(tester), equals(Spacing.xxl));
  });

  testWidgets('編輯模式：內容下方邊距為 xxl；回到檢視模式後恢復 lg + 56 + lg', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    await tapEdit(tester);
    expect(contentPaddingBottom(tester), equals(Spacing.xxl));

    await tapClose(tester);
    expect(contentPaddingBottom(tester), equals(_quickRecordPaddingBottom));
  });

  testWidgets('系統導覽列有底部 inset：內容下方邊距另外加上 inset', (tester) async {
    setBottomInset(tester, 48);

    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    expect(contentPaddingBottom(tester), equals(_quickRecordPaddingBottom + 48));
  });

  testWidgets('系統導覽列有底部 inset、內容需要捲動：捲到底時卡片在「＋」上方 lg', (tester) async {
    setBottomInset(tester, 48);
    tester.view.physicalSize = const Size(800, 300) * tester.view.devicePixelRatio;

    final FakeCatApi api = FakeCatApi();
    await pumpCatProfileScreen(tester, api, screen: const CatProfileScreen.view(catID: 1));
    await emitCat(tester, api, activeCat());

    final double cardTopBefore = tester.getTopLeft(find.byType(CatBasicInfoCard)).dy;

    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pumpAndSettle();

    // 確認真的捲動了，否則下方的比較沒有意義
    expect(tester.getTopLeft(find.byType(CatBasicInfoCard)).dy, lessThan(cardTopBefore));

    final double cardBottom = tester.getBottomLeft(find.byType(CatBasicInfoCard)).dy;
    final double buttonTop = tester.getTopLeft(findQuickRecordButton()).dy;
    expect(cardBottom, moreOrLessEquals(buttonTop - Spacing.lg));
  });
}
