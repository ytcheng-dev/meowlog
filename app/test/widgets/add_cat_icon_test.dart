import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/add_cat_icon.dart';

void main() {
  group('widgets/add_cat_icon', () {
    testContent();
    testSize();
  });
}

Future<void> pumpAddCatIcon(WidgetTester tester, {required double diameter}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: Center(
          child: AddCatIcon(diameter: diameter)
        )
      )
    )
  );
}

// 徽章：包住 add 圖示、最近的 Container
Finder findBadge() {
  return find.ancestor(of: find.byIcon(Icons.add), matching: find.byType(Container)).first;
}

// 依直徑比例驗證各部位的尺寸與徽章位置（以 80dp 為基準：pets 0.5、徽章 0.25、add 0.175、徽章距右緣與下緣 0.2）
void expectGeometry(WidgetTester tester, double diameter) {
  final Rect circle = tester.getRect(find.byType(AddCatIcon));
  final Rect badge = tester.getRect(findBadge());

  expect(circle.size, equals(Size(diameter, diameter)));
  expect(tester.widget<Icon>(find.byIcon(Icons.pets)).size, moreOrLessEquals(diameter * 0.5));
  expect(tester.widget<Icon>(find.byIcon(Icons.add)).size, moreOrLessEquals(diameter * 0.175));
  expect(badge.width, moreOrLessEquals(diameter * 0.25));
  expect(badge.height, moreOrLessEquals(diameter * 0.25));
  expect(circle.right - badge.right, moreOrLessEquals(diameter * 0.2));
  expect(circle.bottom - badge.bottom, moreOrLessEquals(diameter * 0.2));
}

void testContent() {
  testWidgets('顯示 pets 與徽章裡的 add', (tester) async {
    await pumpAddCatIcon(tester, diameter: 80);

    expect(find.descendant(of: find.byType(AddCatIcon), matching: find.byIcon(Icons.pets)), findsOneWidget);
    expect(find.descendant(of: find.byType(AddCatIcon), matching: find.byIcon(Icons.add)), findsOneWidget);
  });
}

void testSize() {
  testWidgets('直徑 80：pets 40、徽章 20、add 14，徽章右下角距圓形右緣與下緣各 16', (tester) async {
    await pumpAddCatIcon(tester, diameter: 80);

    expectGeometry(tester, 80);
  });

  testWidgets('直徑 72：各部位等比例縮小', (tester) async {
    await pumpAddCatIcon(tester, diameter: 72);

    expectGeometry(tester, 72);
  });
}
