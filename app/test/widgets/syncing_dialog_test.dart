import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/syncing_dialog.dart';

void main() {
  group('widgets/syncing_dialog', () {
    testContent();
    testDismiss();
  });
}

// 記錄 showSyncingDialog 的 Future 是否已經完成
class DialogOutcome {
  bool completed = false;
}

// 進度圖示一直在轉，pumpAndSettle 等不到結束，改成推進固定的時間讓開關動畫跑完
Future<void> pumpTransition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

// 放一顆按鈕呼叫 showSyncingDialog，點開後回傳記錄結果的物件
Future<DialogOutcome> pumpSyncingDialog(WidgetTester tester) async {
  final DialogOutcome outcome = DialogOutcome();

  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              await showSyncingDialog(context);
              outcome.completed = true;
            },
            child: const Text('開啟')
          )
        )
      )
    )
  );

  await tester.tap(find.text('開啟'));
  await pumpTransition(tester);

  return outcome;
}

void testContent() {
  testWidgets('顯示轉圈的進度圖示與「同步中」，沒有按鈕', (tester) async {
    await pumpSyncingDialog(tester);

    expect(find.descendant(of: find.byType(SyncingDialog), matching: find.byType(CircularProgressIndicator)), findsOneWidget);
    expect(find.descendant(of: find.byType(SyncingDialog), matching: find.text('同步中')), findsOneWidget);
    expect(find.descendant(of: find.byType(SyncingDialog), matching: find.byWidgetPredicate((widget) => widget is ButtonStyleButton)), findsNothing);
  });
}

void testDismiss() {
  testWidgets('點對話框外面，不會關閉，也沒有回傳', (tester) async {
    final DialogOutcome outcome = await pumpSyncingDialog(tester);

    await tester.tapAt(const Offset(10, 10));
    await pumpTransition(tester);

    expect(find.byType(SyncingDialog), findsOneWidget);
    expect(outcome.completed, isFalse);
  });

  // 返回手勢與返回鍵一樣，都由系統送出 popRoute
  testWidgets('按返回鍵，不會關閉，也沒有回傳', (tester) async {
    final DialogOutcome outcome = await pumpSyncingDialog(tester);

    await tester.binding.handlePopRoute();
    await pumpTransition(tester);

    expect(find.byType(SyncingDialog), findsOneWidget);
    expect(outcome.completed, isFalse);
  });

  testWidgets('畫面以 Navigator.pop 關閉後，showSyncingDialog 完成', (tester) async {
    final DialogOutcome outcome = await pumpSyncingDialog(tester);

    // 返回鍵擋不掉的情況下，畫面仍然可以自己關閉
    await tester.binding.handlePopRoute();
    await pumpTransition(tester);
    expect(find.byType(SyncingDialog), findsOneWidget);

    Navigator.pop(tester.element(find.text('開啟')));
    await pumpTransition(tester);

    expect(find.byType(SyncingDialog), findsNothing);
    expect(outcome.completed, isTrue);
  });
}
