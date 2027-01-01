import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/load_error_view.dart';

void main() {
  group('widgets/load_error_view', () {
    testContent();
    testCallbacks();
  });
}

Future<void> pumpLoadErrorView(WidgetTester tester, {required VoidCallback onRetry}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: LoadErrorView(onRetry: onRetry)
      )
    )
  );
}

void testContent() {
  testWidgets('顯示「讀取失敗」', (tester) async {
    await pumpLoadErrorView(tester, onRetry: () {});

    expect(
      find.descendant(of: find.byType(LoadErrorView), matching: find.text('讀取失敗')),
      findsOneWidget
    );
  });

  testWidgets('顯示「重試」次要按鈕', (tester) async {
    await pumpLoadErrorView(tester, onRetry: () {});

    expect(find.widgetWithText(OutlinedButton, '重試'), findsOneWidget);
  });
}

void testCallbacks() {
  testWidgets('按「重試」會呼叫 onRetry', (tester) async {
    int retryCount = 0;
    await pumpLoadErrorView(tester, onRetry: () => retryCount++);

    await tester.tap(find.widgetWithText(OutlinedButton, '重試'));
    await tester.pump();

    expect(retryCount, equals(1));
  });
}
