import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/constants/record_type.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/record_form/quick_record_sheet.dart';

void main() {
  group('widgets/record_form/quick_record_sheet', () {
    testContents();
    testOpenAndClose();
    testSemantics();
  });
}

// 記錄 showQuickRecordSheet 是否已經回傳，以及回傳的結果
class SheetOutcome {
  bool completed = false;
  RecordType? result;
}

// 直接放進 Scaffold 的 body，用來檢查內容與排列
Future<void> pumpQuickRecordSheet(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: const Scaffold(body: QuickRecordSheet())
    )
  );
}

// 放一顆按鈕呼叫 showQuickRecordSheet，點開後回傳記錄結果的物件
Future<SheetOutcome> openQuickRecordSheet(WidgetTester tester) async {
  final SheetOutcome outcome = SheetOutcome();

  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              outcome.result = await showQuickRecordSheet(context);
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

  // 選單已經開啟，還沒有回傳
  expect(find.byType(QuickRecordSheet), findsOneWidget);
  expect(outcome.completed, isFalse);

  return outcome;
}

Finder findInSheet(Finder matching) {
  return find.descendant(of: find.byType(QuickRecordSheet), matching: matching);
}

// 選單關閉，而且回傳了指定的結果
void expectClosedWith(SheetOutcome outcome, RecordType? result) {
  expect(find.byType(QuickRecordSheet), findsNothing);
  expect(outcome.completed, isTrue);
  expect(outcome.result, equals(result));
}

void testContents() {
  testWidgets('顯示「症狀」與 Icons.sick、「體重」與 Icons.monitor_weight', (tester) async {
    await pumpQuickRecordSheet(tester);

    expect(findInSheet(find.text('症狀')), findsOneWidget);
    expect(findInSheet(find.byIcon(Icons.sick)), findsOneWidget);
    expect(findInSheet(find.text('體重')), findsOneWidget);
    expect(findInSheet(find.byIcon(Icons.monitor_weight)), findsOneWidget);

    // 名稱在自己的圖示下方，同一欄
    expect(tester.getCenter(findInSheet(find.text('症狀'))).dx, moreOrLessEquals(tester.getCenter(findInSheet(find.byIcon(Icons.sick))).dx));
    expect(tester.getCenter(findInSheet(find.text('體重'))).dx, moreOrLessEquals(tester.getCenter(findInSheet(find.byIcon(Icons.monitor_weight))).dx));
  });

  testWidgets('依 RecordType 的順序排列：症狀在體重的左邊，兩個在同一列', (tester) async {
    await pumpQuickRecordSheet(tester);

    final Offset symptomCenter = tester.getCenter(findInSheet(find.byIcon(Icons.sick)));
    final Offset weightCenter = tester.getCenter(findInSheet(find.byIcon(Icons.monitor_weight)));

    expect(symptomCenter.dx, lessThan(weightCenter.dx));
    expect(symptomCenter.dy, moreOrLessEquals(weightCenter.dy));
  });

  testWidgets('不足三個時靠左：三欄等寬，體重在第二欄，中心正好在畫面的中線上', (tester) async {
    await pumpQuickRecordSheet(tester);

    final double screenWidth = MediaQuery.sizeOf(tester.element(find.byType(QuickRecordSheet))).width;

    expect(tester.getCenter(findInSheet(find.byIcon(Icons.monitor_weight))).dx, moreOrLessEquals(screenWidth / 2));
  });
}

void testOpenAndClose() {
  testWidgets('開啟後顯示選單與拖曳把手', (tester) async {
    await openQuickRecordSheet(tester);

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(tester.widget<BottomSheet>(find.byType(BottomSheet)).showDragHandle, isTrue);
  });

  testWidgets('點症狀的圓形：選單關閉，回傳 RecordType.symptom', (tester) async {
    final SheetOutcome outcome = await openQuickRecordSheet(tester);

    await tester.tap(findInSheet(find.byIcon(Icons.sick)));
    await tester.pumpAndSettle();

    expectClosedWith(outcome, RecordType.symptom);
  });

  testWidgets('點體重的圓形：選單關閉，回傳 RecordType.weight', (tester) async {
    final SheetOutcome outcome = await openQuickRecordSheet(tester);

    await tester.tap(findInSheet(find.byIcon(Icons.monitor_weight)));
    await tester.pumpAndSettle();

    expectClosedWith(outcome, RecordType.weight);
  });

  testWidgets('點名稱的文字也有效：點「症狀」，選單關閉，回傳 RecordType.symptom', (tester) async {
    final SheetOutcome outcome = await openQuickRecordSheet(tester);

    await tester.tap(findInSheet(find.text('症狀')));
    await tester.pumpAndSettle();

    expectClosedWith(outcome, RecordType.symptom);
  });

  testWidgets('點選單外面：選單關閉，回傳 null', (tester) async {
    final SheetOutcome outcome = await openQuickRecordSheet(tester);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expectClosedWith(outcome, null);
  });

  testWidgets('按返回鍵：選單關閉，回傳 null', (tester) async {
    final SheetOutcome outcome = await openQuickRecordSheet(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expectClosedWith(outcome, null);
  });

  testWidgets('往下滑：選單關閉，回傳 null', (tester) async {
    final SheetOutcome outcome = await openQuickRecordSheet(tester);

    await tester.drag(find.byType(BottomSheet), const Offset(0, 500));
    await tester.pumpAndSettle();

    expectClosedWith(outcome, null);
  });
}

void testSemantics() {
  testWidgets('每個紀錄類型是按鈕，標籤分別是「症狀」「體重」', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpQuickRecordSheet(tester);

    // 名稱的文字併入每格自己的節點，圖示沒有標籤，所以標籤只有名稱
    expect(tester.getSemantics(findInSheet(find.text('症狀'))), isSemantics(isButton: true, label: '症狀', hasTapAction: true));
    expect(tester.getSemantics(findInSheet(find.text('體重'))), isSemantics(isButton: true, label: '體重', hasTapAction: true));
    handle.dispose();
  });
}
