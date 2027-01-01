import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/date_dialog.dart';

void main() {
  group('widgets/date_dialog', () {
    testContent();
    testResults();
    testTextScale();
  });
}

// 記錄 showDateDialog 是否已經回傳，以及回傳的結果
class DialogOutcome {
  bool completed = false;
  DateDialogResult? result;
}

// 放一顆按鈕呼叫 showDateDialog，點開後回傳記錄結果的物件
Future<DialogOutcome> pumpDateDialog(WidgetTester tester, {DateTime? initialDate, required bool isRequired, DateTime? firstDate, DateTime? lastDate, String? clearDisabledReason}) async {
  final DialogOutcome outcome = DialogOutcome();

  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              outcome.result = await showDateDialog(context, initialDate: initialDate, isRequired: isRequired, firstDate: firstDate, lastDate: lastDate, clearDisabledReason: clearDisabledReason);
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
  return find.descendant(of: find.byType(DateDialog), matching: find.widgetWithText(TextButton, text));
}

CalendarDatePicker picker(WidgetTester tester) {
  return tester.widget<CalendarDatePicker>(find.byType(CalendarDatePicker));
}

void testContent() {
  testWidgets('顯示日曆，以及「取消」「確定」', (tester) async {
    await pumpDateDialog(tester, initialDate: DateTime(2021, 5, 3), isRequired: false);

    expect(find.descendant(of: find.byType(DateDialog), matching: find.byType(CalendarDatePicker)), findsOneWidget);
    expect(findDialogButton('取消'), findsOneWidget);
    expect(findDialogButton('確定'), findsOneWidget);
  });

  testWidgets('選填、有日期時，顯示「清除」', (tester) async {
    await pumpDateDialog(tester, initialDate: DateTime(2021, 5, 3), isRequired: false);

    expect(findDialogButton('清除'), findsOneWidget);
  });

  testWidgets('選填、沒有日期時，不顯示「清除」', (tester) async {
    await pumpDateDialog(tester, isRequired: false);

    expect(findDialogButton('清除'), findsNothing);
    expect(findDialogButton('取消'), findsOneWidget);
    expect(findDialogButton('確定'), findsOneWidget);
  });

  testWidgets('必填、有日期時，不顯示「清除」', (tester) async {
    await pumpDateDialog(tester, initialDate: DateTime(2021, 5, 3), isRequired: true);

    expect(findDialogButton('清除'), findsNothing);
  });

  testWidgets('必填、沒有日期時，不顯示「清除」', (tester) async {
    await pumpDateDialog(tester, isRequired: true);

    expect(findDialogButton('清除'), findsNothing);
  });

  testWidgets('有日期時，日曆一開始選取該日期，去掉時間', (tester) async {
    await pumpDateDialog(tester, initialDate: DateTime(2021, 5, 3, 15, 30), isRequired: false);

    expect(picker(tester).initialDate, equals(DateTime(2021, 5, 3)));
  });

  testWidgets('沒有日期時，日曆一開始選取今天，去掉時間', (tester) async {
    await withClock(Clock.fixed(DateTime(2024, 3, 10, 15, 30)), () async {
      await pumpDateDialog(tester, isRequired: false);

      expect(picker(tester).initialDate, equals(DateTime(2024, 3, 10)));
    });
  });

  testWidgets('沒有傳入範圍時，可選的範圍是 1900/01/01～2100/12/31', (tester) async {
    await pumpDateDialog(tester, initialDate: DateTime(2021, 5, 3), isRequired: false);

    expect(picker(tester).firstDate, equals(DateTime(1900, 1, 1)));
    expect(picker(tester).lastDate, equals(DateTime(2100, 12, 31)));
  });

  testWidgets('傳入範圍時，日曆使用傳入的範圍', (tester) async {
    await pumpDateDialog(tester, initialDate: DateTime(2026, 10, 10), isRequired: false, firstDate: DateTime(2026, 10, 1, 9), lastDate: DateTime(2026, 10, 27, 15));

    expect(picker(tester).firstDate, equals(DateTime(2026, 10, 1)));
    expect(picker(tester).lastDate, equals(DateTime(2026, 10, 27)));
    expect(picker(tester).initialDate, equals(DateTime(2026, 10, 10)));
  });

  testWidgets('範圍是同一天時，日曆停在那一天', (tester) async {
    await pumpDateDialog(tester, initialDate: DateTime(2026, 10, 10), isRequired: false, firstDate: DateTime(2026, 10, 20), lastDate: DateTime(2026, 10, 20));

    expect(picker(tester).initialDate, equals(DateTime(2026, 10, 20)));
  });

  testWidgets('傳入不能清除的原因時，「清除」停用，並顯示原因', (tester) async {
    await pumpDateDialog(tester, initialDate: DateTime(2026, 10, 10), isRequired: false, clearDisabledReason: '不能清除的原因');

    expect(findDialogButton('清除'), findsOneWidget);
    expect(tester.widget<TextButton>(findDialogButton('清除')).onPressed, isNull);
    expect(find.descendant(of: find.byType(DateDialog), matching: find.text('不能清除的原因')), findsOneWidget);
  });

  testWidgets('傳入不能清除的原因、但沒有日期（不顯示「清除」）時，原因也不顯示', (tester) async {
    await pumpDateDialog(tester, isRequired: false, clearDisabledReason: '不能清除的原因');

    expect(findDialogButton('清除'), findsNothing);
    expect(find.text('不能清除的原因'), findsNothing);
  });
}

void testResults() {
  testWidgets('按「取消」，回傳 null 並關閉對話框', (tester) async {
    final DialogOutcome outcome = await pumpDateDialog(tester, initialDate: DateTime(2021, 5, 3), isRequired: false);

    await tester.tap(findDialogButton('取消'));
    await tester.pumpAndSettle();

    expect(find.byType(DateDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, isNull);
  });

  testWidgets('點對話框外面，回傳 null 並關閉對話框', (tester) async {
    final DialogOutcome outcome = await pumpDateDialog(tester, initialDate: DateTime(2021, 5, 3), isRequired: false);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.byType(DateDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, isNull);
  });

  testWidgets('按「清除」，回傳 DateDialogCleared', (tester) async {
    final DialogOutcome outcome = await pumpDateDialog(tester, initialDate: DateTime(2021, 5, 3), isRequired: false);

    await tester.tap(findDialogButton('清除'));
    await tester.pumpAndSettle();

    expect(find.byType(DateDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, isA<DateDialogCleared>());
  });

  testWidgets('「清除」停用時，點了不回傳，對話框也不關閉', (tester) async {
    final DialogOutcome outcome = await pumpDateDialog(tester, initialDate: DateTime(2026, 10, 10), isRequired: false, clearDisabledReason: '不能清除的原因');

    await tester.tap(findDialogButton('清除'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.byType(DateDialog), findsOneWidget);
    expect(outcome.completed, isFalse);
  });

  testWidgets('有日期時直接按「確定」，回傳該日期，去掉時間', (tester) async {
    final DialogOutcome outcome = await pumpDateDialog(tester, initialDate: DateTime(2021, 5, 3, 15, 30), isRequired: false);

    await tester.tap(findDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(find.byType(DateDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, isA<DateDialogPicked>().having((result) => result.date, 'date', DateTime(2021, 5, 3)));
  });

  testWidgets('沒有日期時直接按「確定」，回傳今天，去掉時間', (tester) async {
    await withClock(Clock.fixed(DateTime(2024, 3, 10, 15, 30)), () async {
      final DialogOutcome outcome = await pumpDateDialog(tester, isRequired: false);

      await tester.tap(findDialogButton('確定'));
      await tester.pumpAndSettle();

      expect(outcome.completed, isTrue);
      expect(outcome.result, isA<DateDialogPicked>().having((result) => result.date, 'date', DateTime(2024, 3, 10)));
    });
  });

  testWidgets('日期早於範圍時，停在並選取最早的那一天', (tester) async {
    final DialogOutcome outcome = await pumpDateDialog(tester, initialDate: DateTime(2026, 9, 1), isRequired: false, firstDate: DateTime(2026, 10, 1), lastDate: DateTime(2026, 10, 27));

    expect(picker(tester).initialDate, equals(DateTime(2026, 10, 1)));

    await tester.tap(findDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(outcome.result, isA<DateDialogPicked>().having((result) => result.date, 'date', DateTime(2026, 10, 1)));
  });

  testWidgets('日期晚於範圍時，停在並選取最晚的那一天', (tester) async {
    final DialogOutcome outcome = await pumpDateDialog(tester, initialDate: DateTime(2026, 11, 5), isRequired: false, firstDate: DateTime(2026, 10, 1), lastDate: DateTime(2026, 10, 27));

    expect(picker(tester).initialDate, equals(DateTime(2026, 10, 27)));

    await tester.tap(findDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(outcome.result, isA<DateDialogPicked>().having((result) => result.date, 'date', DateTime(2026, 10, 27)));
  });

  testWidgets('沒有日期、今天晚於範圍時，停在並選取最晚的那一天', (tester) async {
    await withClock(Clock.fixed(DateTime(2026, 10, 27, 15, 30)), () async {
      final DialogOutcome outcome = await pumpDateDialog(tester, isRequired: false, firstDate: DateTime(2026, 10, 1), lastDate: DateTime(2026, 10, 20));

      expect(picker(tester).initialDate, equals(DateTime(2026, 10, 20)));

      await tester.tap(findDialogButton('確定'));
      await tester.pumpAndSettle();

      expect(outcome.result, isA<DateDialogPicked>().having((result) => result.date, 'date', DateTime(2026, 10, 20)));
    });
  });

  testWidgets('範圍帶有時間、日期被調整成最早的那一天時，回傳的日期去掉時間', (tester) async {
    final DialogOutcome outcome = await pumpDateDialog(tester, initialDate: DateTime(2026, 10, 1), isRequired: false, firstDate: DateTime(2026, 10, 1, 9), lastDate: DateTime(2026, 10, 27));

    await tester.tap(findDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(outcome.result, isA<DateDialogPicked>().having((result) => result.date, 'date', DateTime(2026, 10, 1)));
  });

  testWidgets('範圍帶有時間、日期被調整成最晚的那一天時，回傳的日期去掉時間', (tester) async {
    final DialogOutcome outcome = await pumpDateDialog(tester, initialDate: DateTime(2026, 11, 5), isRequired: false, firstDate: DateTime(2026, 10, 1), lastDate: DateTime(2026, 10, 27, 15));

    await tester.tap(findDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(outcome.result, isA<DateDialogPicked>().having((result) => result.date, 'date', DateTime(2026, 10, 27)));
  });

  testWidgets('點另一天再按「確定」，回傳新的日期', (tester) async {
    final DialogOutcome outcome = await pumpDateDialog(tester, initialDate: DateTime(2021, 5, 3), isRequired: false);

    await tester.tap(find.descendant(of: find.byType(CalendarDatePicker), matching: find.text('15')));
    await tester.pumpAndSettle();

    // 點日期不會關閉對話框，也還沒有回傳
    expect(find.byType(DateDialog), findsOneWidget);
    expect(outcome.completed, isFalse);

    await tester.tap(findDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(find.byType(DateDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, isA<DateDialogPicked>().having((result) => result.date, 'date', DateTime(2021, 5, 15)));
  });

  testWidgets('點另一天再按「取消」，回傳 null', (tester) async {
    final DialogOutcome outcome = await pumpDateDialog(tester, initialDate: DateTime(2021, 5, 3), isRequired: false);

    await tester.tap(find.descendant(of: find.byType(CalendarDatePicker), matching: find.text('15')));
    await tester.pumpAndSettle();

    expect(find.byType(DateDialog), findsOneWidget);
    expect(outcome.completed, isFalse);

    await tester.tap(findDialogButton('取消'));
    await tester.pumpAndSettle();

    expect(find.byType(DateDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, isNull);
  });
}

void testTextScale() {
  // 手機直向 360×640dp；9 月的月份名稱（September）最長，標題列最擠
  for (final double scale in [1.3, 1.5]) {
    for (final bool isRequired in [false, true]) {
      final String clearLabel = isRequired ? '沒有「清除」' : '有「清除」';

      testWidgets('字型放大 $scale 倍、$clearLabel時，不會溢出', (tester) async {
        tester.view.physicalSize = const Size(1080, 1920);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await pumpDateDialog(tester, initialDate: DateTime(2021, 9, 15), isRequired: isRequired);

        expect(findDialogButton('清除'), isRequired ? findsNothing : findsOneWidget);
        expect(MediaQuery.textScalerOf(tester.element(find.byType(DateDialog))).scale(10), moreOrLessEquals(10 * scale));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('字型放大 $scale 倍、有不能清除的原因時，不會溢出', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpDateDialog(tester, initialDate: DateTime(2021, 9, 15), isRequired: false, clearDisabledReason: '有結束日時不能清除開始日，請先清除結束日');

      expect(find.text('有結束日時不能清除開始日，請先清除結束日'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
