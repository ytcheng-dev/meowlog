import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/add_cat_button.dart';
import 'package:meowlog/widgets/add_cat_icon.dart';

void main() {
  group('widgets/add_cat_button', () {
    testContent();
    testCallbacks();
  });
}

Future<void> pumpAddCatButton(WidgetTester tester, {VoidCallback? onPressed}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: Center(
          child: AddCatButton(onPressed: onPressed ?? () {})
        )
      )
    )
  );
}

void testContent() {
  testWidgets('顯示直徑 80 的新增貓咪圖案，按鈕大小為 80×80', (tester) async {
    await pumpAddCatButton(tester);

    final Finder icon = find.descendant(of: find.byType(AddCatButton), matching: find.byType(AddCatIcon));
    expect(icon, findsOneWidget);
    expect(tester.widget<AddCatIcon>(icon).diameter, equals(80));
    expect(tester.getSize(find.byType(AddCatButton)), equals(const Size(80, 80)));
  });

  testWidgets('沒有文字；tooltip 與無障礙標籤為「新增貓咪」', (tester) async {
    await pumpAddCatButton(tester);

    expect(find.descendant(of: find.byType(AddCatButton), matching: find.byType(Text)), findsNothing);
    expect(find.byTooltip('新增貓咪'), findsOneWidget);
  });
}

void testCallbacks() {
  testWidgets('點按鈕會呼叫 onPressed', (tester) async {
    int pressCount = 0;
    await pumpAddCatButton(tester, onPressed: () => pressCount++);

    await tester.tap(find.byType(AddCatButton));
    await tester.pump();

    expect(pressCount, equals(1));
  });

  testWidgets('點徽章的位置也會呼叫 onPressed', (tester) async {
    int pressCount = 0;
    await pumpAddCatButton(tester, onPressed: () => pressCount++);

    // 徽章被上方的點擊層蓋住，以座標點擊
    await tester.tapAt(tester.getCenter(find.byIcon(Icons.add)));
    await tester.pump();

    expect(pressCount, equals(1));
  });
}
