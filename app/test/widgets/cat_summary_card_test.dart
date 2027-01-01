import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/models/cat.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/cat_avatar.dart';
import 'package:meowlog/widgets/cat_summary_card.dart';

void main() {
  group('widgets/cat_summary_card', () {
    testContent();
    testArchived();
    testCallbacks();
    testHeight();
  });
}

Cat activeCat({String name = '貓A'}) => Cat(catID: 1, name: name, isArchived: false);
Cat archivedCat() => Cat(catID: 1, name: '貓A', isArchived: true);

// 卡片放在固定寬度、高度不受限的位置，高度由卡片自己的內容決定
Future<void> pumpCatSummaryCard(
  WidgetTester tester, {
  required Cat cat,
  VoidCallback? onTap,
  double textScale = 1.0
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 160,
            child: CatSummaryCard(cat: cat, onTap: onTap ?? () {})
          )
        )
      )
    )
  );
}

void expectHeightMatches(WidgetTester tester) {
  final double expected = CatSummaryCard.height(tester.element(find.byType(CatSummaryCard)));

  expect(tester.getSize(find.byType(CatSummaryCard)).height, moreOrLessEquals(expected));
}

void testContent() {
  testWidgets('顯示貓名與直徑 72 的頭像', (tester) async {
    await pumpCatSummaryCard(tester, cat: activeCat());

    expect(find.descendant(of: find.byType(CatSummaryCard), matching: find.text('貓A')), findsOneWidget);
    expect(tester.getSize(find.byType(CatAvatar)), equals(const Size(72, 72)));
  });

  testWidgets('貓名過長：只顯示一行，超出的部分以「…」省略', (tester) async {
    await pumpCatSummaryCard(tester, cat: activeCat(name: '很長很長很長很長很長很長很長很長的名字'));

    final Text name = tester.widget<Text>(find.text('很長很長很長很長很長很長很長很長的名字'));
    expect(name.maxLines, equals(1));
    expect(name.overflow, equals(TextOverflow.ellipsis));
    expect(tester.takeException(), isNull);
    expectHeightMatches(tester);
  });
}

void testArchived() {
  testWidgets('未封存：不顯示 inventory_2', (tester) async {
    await pumpCatSummaryCard(tester, cat: activeCat());

    expect(find.byIcon(Icons.inventory_2), findsNothing);
  });

  testWidgets('已封存：右上角顯示 inventory_2，無障礙標籤「已封存」，不是按鈕', (tester) async {
    await pumpCatSummaryCard(tester, cat: archivedCat());

    final Finder icon = find.descendant(of: find.byType(CatSummaryCard), matching: find.byIcon(Icons.inventory_2));
    expect(icon, findsOneWidget);
    expect(tester.widget<Icon>(icon).semanticLabel, equals('已封存'));
    expect(find.ancestor(of: icon, matching: find.byType(IconButton)), findsNothing);

    final Rect card = tester.getRect(find.byType(CatSummaryCard));
    final Rect iconRect = tester.getRect(icon);
    expect(iconRect.top - card.top, moreOrLessEquals(Spacing.sm));
    expect(card.right - iconRect.right, moreOrLessEquals(Spacing.sm));
  });
}

void testCallbacks() {
  testWidgets('點卡片會呼叫 onTap', (tester) async {
    int tapCount = 0;
    await pumpCatSummaryCard(tester, cat: activeCat(), onTap: () => tapCount++);

    await tester.tap(find.byType(CatSummaryCard));
    await tester.pump();

    expect(tapCount, equals(1));
  });

  testWidgets('已封存的卡片也可以點，點 inventory_2 的位置同樣呼叫 onTap', (tester) async {
    int tapCount = 0;
    await pumpCatSummaryCard(tester, cat: archivedCat(), onTap: () => tapCount++);

    await tester.tap(find.byIcon(Icons.inventory_2));
    await tester.pump();

    expect(tapCount, equals(1));
  });
}

void testHeight() {
  // 中文、英文、含 emoji 的名字，在系統字型 1.0 與 1.5 倍時，卡片實際高度都等於 height(context)
  const List<String> names = ['小橘', 'Mochi', '🐱咪咪'];

  for (final double textScale in [1.0, 1.5]) {
    for (final String name in names) {
      testWidgets('textScaler $textScale、名字「$name」：實際高度等於 height(context)', (tester) async {
        await pumpCatSummaryCard(tester, cat: activeCat(name: name), textScale: textScale);

        expectHeightMatches(tester);
      });
    }
  }
}
