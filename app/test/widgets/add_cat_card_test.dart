import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/add_cat_card.dart';
import 'package:meowlog/widgets/add_cat_icon.dart';

void main() {
  group('widgets/add_cat_card', () {
    testContent();
    testCallbacks();
  });
}

// 總覽的格狀排列會給卡片固定的寬高，這裡也用固定大小
Future<void> pumpAddCatCard(WidgetTester tester, {VoidCallback? onTap}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 160,
            height: 200,
            child: AddCatCard(onTap: onTap ?? () {})
          )
        )
      )
    )
  );
}

void testContent() {
  testWidgets('顯示直徑 72 的新增貓咪圖案，沒有文字', (tester) async {
    await pumpAddCatCard(tester);

    final Finder icon = find.descendant(of: find.byType(AddCatCard), matching: find.byType(AddCatIcon));
    expect(icon, findsOneWidget);
    expect(tester.widget<AddCatIcon>(icon).diameter, equals(72));
    expect(find.descendant(of: find.byType(AddCatCard), matching: find.byType(Text)), findsNothing);
  });

  testWidgets('卡片被拉高時，圖案仍在卡片正中央', (tester) async {
    await pumpAddCatCard(tester);

    final Offset cardCenter = tester.getCenter(find.byType(AddCatCard));
    final Offset iconCenter = tester.getCenter(find.byType(AddCatIcon));
    expect(iconCenter.dx, moreOrLessEquals(cardCenter.dx));
    expect(iconCenter.dy, moreOrLessEquals(cardCenter.dy));
  });

  testWidgets('tooltip 與無障礙標籤為「新增貓咪」', (tester) async {
    await pumpAddCatCard(tester);

    expect(find.byTooltip('新增貓咪'), findsOneWidget);
  });
}

void testCallbacks() {
  testWidgets('點卡片會呼叫 onTap', (tester) async {
    int tapCount = 0;
    await pumpAddCatCard(tester, onTap: () => tapCount++);

    await tester.tap(find.byType(AddCatCard));
    await tester.pump();

    expect(tapCount, equals(1));
  });

  testWidgets('點圖案以外的卡片區域（左上角）也會呼叫 onTap', (tester) async {
    int tapCount = 0;
    await pumpAddCatCard(tester, onTap: () => tapCount++);

    await tester.tapAt(tester.getTopLeft(find.byType(AddCatCard)) + const Offset(Spacing.lg, Spacing.lg));
    await tester.pump();

    expect(tapCount, equals(1));
  });
}
