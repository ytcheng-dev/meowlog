import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/sync_choice_dialog.dart';

void main() {
  group('widgets/sync_choice_dialog', () {
    testContent();
    testSelection();
    testSemantics();
    testResults();
    testTextScale();
  });
}

// 兩張卡片的時間與數量都不同，文字或數量對調時才測得出來。時間用本機時間轉成 UTC，不受執行測試的時區影響
final DateTime cloudUploadedAt = DateTime(2026, 10, 12, 21, 5).toUtc();
const int cloudCatCount = 2;
final DateTime localModifiedAt = DateTime(2026, 10, 20, 8, 30).toUtc();
const int localCatCount = 3;

// 記錄 showSyncChoiceDialog 是否已經回傳，以及回傳的結果
class DialogOutcome {
  bool completed = false;
  SyncChoice? result;
}

// 放一顆按鈕呼叫 showSyncChoiceDialog，點開後回傳記錄結果的物件
Future<DialogOutcome> pumpSyncChoiceDialog(WidgetTester tester, {bool hasLocalModifiedAt = true}) async {
  final DialogOutcome outcome = DialogOutcome();

  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              outcome.result = await showSyncChoiceDialog(
                context,
                cloudUploadedAt: cloudUploadedAt,
                cloudCatCount: cloudCatCount,
                localModifiedAt: hasLocalModifiedAt ? localModifiedAt : null,
                localCatCount: localCatCount
              );
              outcome.completed = true;
            },
            child: const Text('開啟')
          )
        )
      )
    )
  );

  await tester.tap(find.text('開啟'));
  await tester.pumpAndSettle();

  return outcome;
}

Finder findDialogButton(String text) {
  return find.descendant(of: find.byType(SyncChoiceDialog), matching: find.widgetWithText(TextButton, text));
}

// 卡片標題往上最近的 InkWell 就是整張卡片
Finder findCard(String title) {
  return find.ancestor(
    of: find.descendant(of: find.byType(SyncChoiceDialog), matching: find.text(title)),
    matching: find.byType(InkWell)
  ).first;
}

Finder findInCard(String title, Finder matching) {
  return find.descendant(of: findCard(title), matching: matching);
}

bool isConfirmEnabled(WidgetTester tester) {
  return tester.widget<TextButton>(findDialogButton('確定')).onPressed != null;
}

// 以圖示判斷卡片是否選取
void expectSelected(String title, bool isSelected) {
  expect(findInCard(title, find.byIcon(Icons.check_circle)), isSelected ? findsOneWidget : findsNothing);
  expect(findInCard(title, find.byIcon(Icons.radio_button_unchecked)), isSelected ? findsNothing : findsOneWidget);
}

Future<void> tapCard(WidgetTester tester, String title) async {
  await tester.tap(findCard(title));
  await tester.pumpAndSettle();
}

void testContent() {
  testWidgets('顯示標題、內文，以及「取消」「確定」', (tester) async {
    await pumpSyncChoiceDialog(tester);

    expect(find.descendant(of: find.byType(SyncChoiceDialog), matching: find.text('要使用哪一份資料？')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SyncChoiceDialog),
        matching: find.text('這支手機和雲端備份的資料不同。請選擇要保留的一份，另一份會被覆蓋，無法復原。', findRichText: true)
      ),
      findsOneWidget
    );
    expect(findDialogButton('取消'), findsOneWidget);
    expect(findDialogButton('確定'), findsOneWidget);
  });

  testWidgets('「雲端備份」卡片在上，「這支手機」卡片在下', (tester) async {
    await pumpSyncChoiceDialog(tester);

    expect(tester.getTopLeft(findCard('雲端備份')).dy, lessThan(tester.getTopLeft(findCard('這支手機')).dy));
  });

  testWidgets('「雲端備份」卡片顯示「上傳時間」、雲端的時間與貓的數量', (tester) async {
    await pumpSyncChoiceDialog(tester);

    expect(findInCard('雲端備份', find.text('上傳時間')), findsOneWidget);
    expect(findInCard('雲端備份', find.text('2026/10/12 21:05')), findsOneWidget);
    expect(findInCard('雲端備份', find.text('貓 $cloudCatCount 隻')), findsOneWidget);
  });

  testWidgets('「這支手機」卡片顯示「最後修改」、本機的時間與貓的數量', (tester) async {
    await pumpSyncChoiceDialog(tester);

    expect(findInCard('這支手機', find.text('最後修改')), findsOneWidget);
    expect(findInCard('這支手機', find.text('2026/10/20 08:30')), findsOneWidget);
    expect(findInCard('這支手機', find.text('貓 $localCatCount 隻')), findsOneWidget);
  });

  testWidgets('這支手機的時間是 null 時，顯示「尚未修改」', (tester) async {
    await pumpSyncChoiceDialog(tester, hasLocalModifiedAt: false);

    expect(findInCard('這支手機', find.text('尚未修改')), findsOneWidget);
  });

  testWidgets('開啟時兩張都不選取', (tester) async {
    await pumpSyncChoiceDialog(tester);

    expectSelected('雲端備份', false);
    expectSelected('這支手機', false);
  });

  testWidgets('還沒選取時「確定」停用', (tester) async {
    await pumpSyncChoiceDialog(tester);

    expect(isConfirmEnabled(tester), isFalse);
  });
}

void testSelection() {
  testWidgets('點「雲端備份」，選取它，「確定」變成可以按', (tester) async {
    await pumpSyncChoiceDialog(tester);

    await tapCard(tester, '雲端備份');

    expectSelected('雲端備份', true);
    expectSelected('這支手機', false);
    expect(isConfirmEnabled(tester), isTrue);
  });

  testWidgets('點「這支手機」，選取它，「確定」變成可以按', (tester) async {
    await pumpSyncChoiceDialog(tester);

    await tapCard(tester, '這支手機');

    expectSelected('雲端備份', false);
    expectSelected('這支手機', true);
    expect(isConfirmEnabled(tester), isTrue);
  });

  testWidgets('先點「雲端備份」再點「這支手機」，只剩「這支手機」被選取', (tester) async {
    await pumpSyncChoiceDialog(tester);

    await tapCard(tester, '雲端備份');
    expectSelected('雲端備份', true);
    expectSelected('這支手機', false);

    await tapCard(tester, '這支手機');
    expectSelected('雲端備份', false);
    expectSelected('這支手機', true);
    expect(isConfirmEnabled(tester), isTrue);
  });
}

void testSemantics() {
  testWidgets('兩張卡片標為單選項目，並說明是否已選取', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpSyncChoiceDialog(tester);

    expect(tester.getSemantics(findCard('雲端備份')), isSemantics(isInMutuallyExclusiveGroup: true, hasCheckedState: true, isChecked: false));
    expect(tester.getSemantics(findCard('這支手機')), isSemantics(isInMutuallyExclusiveGroup: true, hasCheckedState: true, isChecked: false));

    await tapCard(tester, '雲端備份');

    expect(tester.getSemantics(findCard('雲端備份')), isSemantics(isInMutuallyExclusiveGroup: true, hasCheckedState: true, isChecked: true));
    expect(tester.getSemantics(findCard('這支手機')), isSemantics(isInMutuallyExclusiveGroup: true, hasCheckedState: true, isChecked: false));
    handle.dispose();
  });
}

void testResults() {
  testWidgets('還沒選取時按「確定」，不關閉也沒有回傳', (tester) async {
    final DialogOutcome outcome = await pumpSyncChoiceDialog(tester);

    await tester.tap(findDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(find.byType(SyncChoiceDialog), findsOneWidget);
    expect(outcome.completed, isFalse);
  });

  testWidgets('選「雲端備份」再按「確定」，回傳 SyncChoice.cloud 並關閉', (tester) async {
    final DialogOutcome outcome = await pumpSyncChoiceDialog(tester);

    await tapCard(tester, '雲端備份');

    // 點卡片不會關閉對話框，也還沒有回傳
    expect(find.byType(SyncChoiceDialog), findsOneWidget);
    expect(outcome.completed, isFalse);

    await tester.tap(findDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(find.byType(SyncChoiceDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, equals(SyncChoice.cloud));
  });

  testWidgets('選「這支手機」再按「確定」，回傳 SyncChoice.local 並關閉', (tester) async {
    final DialogOutcome outcome = await pumpSyncChoiceDialog(tester);

    await tapCard(tester, '這支手機');

    expect(find.byType(SyncChoiceDialog), findsOneWidget);
    expect(outcome.completed, isFalse);

    await tester.tap(findDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(find.byType(SyncChoiceDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, equals(SyncChoice.local));
  });

  testWidgets('先選「雲端備份」再改選「這支手機」，按「確定」回傳 SyncChoice.local', (tester) async {
    final DialogOutcome outcome = await pumpSyncChoiceDialog(tester);

    await tapCard(tester, '雲端備份');
    expect(outcome.completed, isFalse);

    await tapCard(tester, '這支手機');
    expect(outcome.completed, isFalse);

    await tester.tap(findDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(outcome.completed, isTrue);
    expect(outcome.result, equals(SyncChoice.local));
  });

  testWidgets('還沒選取時按「取消」，回傳 null 並關閉', (tester) async {
    final DialogOutcome outcome = await pumpSyncChoiceDialog(tester);

    await tester.tap(findDialogButton('取消'));
    await tester.pumpAndSettle();

    expect(find.byType(SyncChoiceDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, isNull);
  });

  testWidgets('選取後按「取消」，回傳 null 並關閉', (tester) async {
    final DialogOutcome outcome = await pumpSyncChoiceDialog(tester);

    await tapCard(tester, '雲端備份');
    expectSelected('雲端備份', true);
    expect(outcome.completed, isFalse);

    await tester.tap(findDialogButton('取消'));
    await tester.pumpAndSettle();

    expect(find.byType(SyncChoiceDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, isNull);
  });

  testWidgets('點對話框外面，回傳 null 並關閉', (tester) async {
    final DialogOutcome outcome = await pumpSyncChoiceDialog(tester);

    await tapCard(tester, '雲端備份');

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.byType(SyncChoiceDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, isNull);
  });

  testWidgets('按返回鍵，回傳 null 並關閉', (tester) async {
    final DialogOutcome outcome = await pumpSyncChoiceDialog(tester);

    await tapCard(tester, '雲端備份');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(SyncChoiceDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, isNull);
  });
}

void testTextScale() {
  // 手機直向 360×640dp
  for (final double scale in [1.3, 1.5]) {
    testWidgets('字型放大 $scale 倍時，不會溢出', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpSyncChoiceDialog(tester);

      expect(MediaQuery.textScalerOf(tester.element(find.byType(SyncChoiceDialog))).scale(10), moreOrLessEquals(10 * scale));
      expect(tester.takeException(), isNull);
    });
  }
}
