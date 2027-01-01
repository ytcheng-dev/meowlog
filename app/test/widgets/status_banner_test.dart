import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/status_banner.dart';

void main() {
  group('widgets/status_banner', () {
    testContent();
  });
}

Future<void> pumpStatusBanner(WidgetTester tester, {required IconData icon, required String message}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: StatusBanner(icon: icon, message: message)
      )
    )
  );
}

void testContent() {
  testWidgets('顯示傳入的圖示', (tester) async {
    await pumpStatusBanner(tester, icon: Icons.inventory_2, message: '已封存，不會出現在總覽');

    expect(
      find.descendant(of: find.byType(StatusBanner), matching: find.byIcon(Icons.inventory_2)),
      findsOneWidget
    );
  });

  testWidgets('顯示傳入的文字', (tester) async {
    await pumpStatusBanner(tester, icon: Icons.inventory_2, message: '已封存，不會出現在總覽');

    expect(
      find.descendant(of: find.byType(StatusBanner), matching: find.text('已封存，不會出現在總覽')),
      findsOneWidget
    );
  });

  testWidgets('傳入其他圖示與文字時，顯示傳入的內容', (tester) async {
    await pumpStatusBanner(tester, icon: Icons.info, message: '測試訊息');

    expect(
      find.descendant(of: find.byType(StatusBanner), matching: find.byIcon(Icons.info)),
      findsOneWidget
    );
    expect(
      find.descendant(of: find.byType(StatusBanner), matching: find.text('測試訊息')),
      findsOneWidget
    );
  });
}
