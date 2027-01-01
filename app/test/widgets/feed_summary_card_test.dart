import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/models/cat.dart';
import 'package:meowlog/models/feed.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/view_data/feed_summary_data.dart';
import 'package:meowlog/widgets/feed_summary_card.dart';

void main() {
  group('widgets/feed_summary_card', () {
    testFeedBlock();
    testAcceptanceArea();
    testAcceptanceGroups();
    testAcceptanceNotes();
    testCallbacks();
  });
}

// 手機寬 360dp 扣掉畫面左右邊距 lg（16dp）
const double cardWidth = 328;

Feed testFeed({String foodName = '飼料A', DateTime? startDate, DateTime? endDate, String? note}) {
  return Feed(feedID: 1, foodName: foodName, startDate: startDate, endDate: endDate, note: note);
}

Cat testCat(int catID, String name) => Cat(catID: catID, name: name, isArchived: false);

FeedSummaryData testData({
  Feed? feed,
  List<AcceptanceGroup> groups = const [],
  List<AcceptanceNoteLine> notes = const []
}) {
  return FeedSummaryData(
    feed: feed ?? testFeed(startDate: DateTime(2026, 10, 1)),
    acceptanceGroups: groups,
    acceptanceNotes: notes
  );
}

// 卡片放在固定寬度、高度不受限的位置，高度由卡片自己的內容決定
Future<void> pumpFeedSummaryCard(
  WidgetTester tester, {
  required FeedSummaryData data,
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
            width: cardWidth,
            child: FeedSummaryCard(data: data, onTap: onTap ?? () {})
          )
        )
      )
    )
  );
}

Rect cardRect(WidgetTester tester) => tester.getRect(find.byType(FeedSummaryCard));

// 離這段文字最近的 Ink：貓名所在的膠囊、接受度文字所在的上段、備註所在的下段
Finder inkOf(Finder text) => find.ancestor(of: text, matching: find.byType(Ink)).first;

Finder textInCard(String text) => find.descendant(of: find.byType(FeedSummaryCard), matching: find.text(text));

void testFeedBlock() {
  testWidgets('顯示 rice_bowl，圖示方塊是 40×40', (tester) async {
    await pumpFeedSummaryCard(tester, data: testData());

    final Finder icon = find.descendant(of: find.byType(FeedSummaryCard), matching: find.byIcon(Icons.rice_bowl));
    expect(icon, findsOneWidget);
    expect(tester.getSize(find.ancestor(of: icon, matching: find.byType(Container)).first), equals(const Size(40, 40)));
  });

  testWidgets('品名最多兩行，超過以「…」省略', (tester) async {
    const String longName = '很長很長很長很長很長很長很長很長很長很長很長很長很長很長很長很長很長很長的飼料名稱';
    await pumpFeedSummaryCard(tester, data: testData(feed: testFeed(foodName: longName)));

    final Text name = tester.widget<Text>(textInCard(longName));
    expect(name.maxLines, equals(2));
    expect(name.overflow, equals(TextOverflow.ellipsis));
    expect(tester.takeException(), isNull);
  });

  testWidgets('沒有開始日：顯示「尚未開始」', (tester) async {
    await pumpFeedSummaryCard(tester, data: testData(feed: testFeed()));

    expect(textInCard('尚未開始'), findsOneWidget);
  });

  testWidgets('有開始日、沒有結束日：顯示「2026/10/01～」', (tester) async {
    await pumpFeedSummaryCard(tester, data: testData(feed: testFeed(startDate: DateTime(2026, 10, 1))));

    expect(textInCard('2026/10/01～'), findsOneWidget);
  });

  testWidgets('有開始日、也有結束日：顯示「2026/09/01～2026/10/01」', (tester) async {
    await pumpFeedSummaryCard(
      tester,
      data: testData(feed: testFeed(startDate: DateTime(2026, 9, 1), endDate: DateTime(2026, 10, 1)))
    );

    expect(textInCard('2026/09/01～2026/10/01'), findsOneWidget);
  });

  testWidgets('有換糧備註：顯示一行，超過以「…」省略', (tester) async {
    const String longNote = '很長很長很長很長很長很長很長很長很長很長很長很長很長很長的換糧備註';
    await pumpFeedSummaryCard(tester, data: testData(feed: testFeed(note: longNote)));

    final Text note = tester.widget<Text>(textInCard(longNote));
    expect(note.maxLines, equals(1));
    expect(note.overflow, equals(TextOverflow.ellipsis));
    expect(tester.takeException(), isNull);
  });

  testWidgets('沒有換糧備註：只有品名與食用起訖時間兩段文字', (tester) async {
    await pumpFeedSummaryCard(tester, data: testData(feed: testFeed()));

    expect(find.descendant(of: find.byType(FeedSummaryCard), matching: find.byType(Text)), findsNWidgets(2));
  });
}

void testAcceptanceArea() {
  testWidgets('沒有接受度：不顯示接受度區域', (tester) async {
    await pumpFeedSummaryCard(tester, data: testData());

    expect(find.descendant(of: find.byType(FeedSummaryCard), matching: find.byType(Ink)), findsNothing);
  });

  testWidgets('有接受度、沒有備註：上段左右貼齊卡片邊緣，延伸到卡片底部', (tester) async {
    await pumpFeedSummaryCard(
      tester,
      data: testData(groups: [AcceptanceGroup(acceptanceOptText: '喜歡', cats: [testCat(1, '貓A')])])
    );

    final Rect card = cardRect(tester);
    final Rect upper = tester.getRect(inkOf(textInCard('喜歡')));
    expect(upper.left, moreOrLessEquals(card.left));
    expect(upper.right, moreOrLessEquals(card.right));
    expect(upper.bottom, moreOrLessEquals(card.bottom));
  });

  testWidgets('有接受度、也有備註：上段接著下段，下段左右貼齊卡片邊緣，延伸到卡片底部', (tester) async {
    final Cat catA = testCat(1, '貓A');
    await pumpFeedSummaryCard(
      tester,
      data: testData(
        groups: [AcceptanceGroup(acceptanceOptText: '喜歡', cats: [catA])],
        notes: [AcceptanceNoteLine(cat: catA, note: '吃得很快')]
      )
    );

    final Rect card = cardRect(tester);
    final Rect upper = tester.getRect(inkOf(textInCard('喜歡')));
    final Rect lower = tester.getRect(inkOf(textInCard('吃得很快')));
    expect(lower.top, moreOrLessEquals(upper.bottom));
    expect(lower.left, moreOrLessEquals(card.left));
    expect(lower.right, moreOrLessEquals(card.right));
    expect(lower.bottom, moreOrLessEquals(card.bottom));
  });
}

void testAcceptanceGroups() {
  testWidgets('各列依傳入的順序由上到下，同一列的膠囊依傳入的順序由左到右', (tester) async {
    await pumpFeedSummaryCard(
      tester,
      data: testData(groups: [
        AcceptanceGroup(acceptanceOptText: '喜歡', cats: [testCat(1, '貓A'), testCat(3, '貓C')]),
        AcceptanceGroup(acceptanceOptText: '普通', cats: [testCat(2, '貓B')])
      ])
    );

    expect(tester.getTopLeft(textInCard('喜歡')).dy, lessThan(tester.getTopLeft(textInCard('普通')).dy));

    final Rect pillA = tester.getRect(inkOf(textInCard('貓A')));
    final Rect pillC = tester.getRect(inkOf(textInCard('貓C')));
    final Rect pillB = tester.getRect(inkOf(textInCard('貓B')));
    expect(pillC.top, moreOrLessEquals(pillA.top));
    expect(pillA.right, lessThan(pillC.left));
    expect(pillB.top, greaterThan(pillA.bottom));
  });

  testWidgets('接受度文字和圖示方塊左緣對齊，第一個膠囊從文字左緣 64dp 處開始', (tester) async {
    await pumpFeedSummaryCard(
      tester,
      data: testData(groups: [AcceptanceGroup(acceptanceOptText: '喜歡', cats: [testCat(1, '貓A')])])
    );

    final double contentLeft = cardRect(tester).left + Spacing.lg;
    expect(tester.getTopLeft(textInCard('喜歡')).dx, moreOrLessEquals(contentLeft));
    expect(tester.getTopLeft(inkOf(textInCard('貓A'))).dx, moreOrLessEquals(contentLeft + 64));
  });

  testWidgets('接受度文字過長：只顯示一行，超過以「…」省略', (tester) async {
    const String longText = '非常非常喜歡這款飼料';
    await pumpFeedSummaryCard(
      tester,
      data: testData(groups: [AcceptanceGroup(acceptanceOptText: longText, cats: [testCat(1, '貓A')])])
    );

    final Text label = tester.widget<Text>(textInCard(longText));
    expect(label.maxLines, equals(1));
    expect(label.overflow, equals(TextOverflow.ellipsis));
    expect(tester.getSize(textInCard(longText)).width, lessThanOrEqualTo(64));
    expect(tester.takeException(), isNull);
  });

  testWidgets('膠囊裡的貓名過長：寬度最多 64dp，以「…」省略', (tester) async {
    const String longName = '很長很長很長的貓名';
    await pumpFeedSummaryCard(
      tester,
      data: testData(groups: [AcceptanceGroup(acceptanceOptText: '喜歡', cats: [testCat(1, longName)])])
    );

    final Text name = tester.widget<Text>(textInCard(longName));
    expect(name.maxLines, equals(1));
    expect(name.overflow, equals(TextOverflow.ellipsis));
    expect(tester.getSize(textInCard(longName)).width, lessThanOrEqualTo(64));
    expect(tester.takeException(), isNull);
  });

  testWidgets('膠囊放不下時換行，換行後和第一個膠囊的左緣對齊', (tester) async {
    final List<Cat> cats = [for (int i = 1; i <= 8; i++) testCat(i, '貓$i')];
    await pumpFeedSummaryCard(
      tester,
      data: testData(groups: [AcceptanceGroup(acceptanceOptText: '喜歡', cats: cats)])
    );

    final Rect first = tester.getRect(inkOf(textInCard('貓1')));
    final Rect last = tester.getRect(inkOf(textInCard('貓8')));
    expect(last.top, greaterThan(first.bottom));

    final Iterable<Rect> wrapped = [
      for (final Cat cat in cats) tester.getRect(inkOf(textInCard(cat.name)))
    ].where((rect) => rect.top > first.bottom);
    expect(wrapped, isNotEmpty);
    expect(wrapped.map((rect) => rect.left).reduce((a, b) => a < b ? a : b), moreOrLessEquals(first.left));
    expect(tester.takeException(), isNull);
  });

  // 字型放大時膠囊會變高，接受度文字仍要和同一列第一個膠囊垂直置中
  for (final double textScale in [1.0, 1.5]) {
    testWidgets('textScaler $textScale：接受度文字和同一列第一個膠囊的垂直中心相同', (tester) async {
      await pumpFeedSummaryCard(
        tester,
        data: testData(groups: [AcceptanceGroup(acceptanceOptText: '喜歡', cats: [testCat(1, '貓A'), testCat(2, '貓B')])]),
        textScale: textScale
      );

      expect(
        tester.getCenter(textInCard('喜歡')).dy,
        moreOrLessEquals(tester.getCenter(inkOf(textInCard('貓A'))).dy)
      );
      expect(tester.takeException(), isNull);
    });
  }
}

void testAcceptanceNotes() {
  testWidgets('沒有備註：不顯示下段', (tester) async {
    await pumpFeedSummaryCard(
      tester,
      data: testData(groups: [AcceptanceGroup(acceptanceOptText: '喜歡', cats: [testCat(1, '貓A')])])
    );

    // 只有上段與膠囊兩個 Ink
    expect(find.descendant(of: find.byType(FeedSummaryCard), matching: find.byType(Ink)), findsNWidgets(2));
  });

  testWidgets('每隻貓一行，依傳入的順序；每一行的備註從貓名左緣 56dp 再加上 sm（8dp）處開始', (tester) async {
    final Cat catA = testCat(1, '貓A');
    final Cat catB = testCat(2, '長名字的貓');
    await pumpFeedSummaryCard(
      tester,
      data: testData(
        groups: [AcceptanceGroup(acceptanceOptText: '喜歡', cats: [catA, catB])],
        notes: [
          AcceptanceNoteLine(cat: catA, note: '吃得很快'),
          AcceptanceNoteLine(cat: catB, note: '會挑顆粒')
        ]
      )
    );

    final Rect noteA = tester.getRect(textInCard('吃得很快'));
    final Rect noteB = tester.getRect(textInCard('會挑顆粒'));
    expect(noteA.bottom, lessThan(noteB.top));

    final double contentLeft = cardRect(tester).left + Spacing.lg;
    expect(noteA.left, moreOrLessEquals(contentLeft + 56 + Spacing.sm));
    expect(noteB.left, moreOrLessEquals(noteA.left));

    // 貓名同時出現在膠囊與備註行，以下段的範圍區分
    final Finder lower = inkOf(textInCard('吃得很快'));
    expect(find.descendant(of: lower, matching: find.text('貓A')), findsOneWidget);
    expect(find.descendant(of: lower, matching: find.text('長名字的貓')), findsOneWidget);
  });

  testWidgets('備註行的貓名過長：寬度最多 56dp，以「…」省略；備註只顯示一行，超過以「…」省略', (tester) async {
    const String longName = '很長很長很長的貓名';
    const String longNote = '很長很長很長很長很長很長很長很長很長很長很長很長很長很長的接受度備註';
    final Cat cat = testCat(1, longName);
    await pumpFeedSummaryCard(
      tester,
      data: testData(
        groups: [AcceptanceGroup(acceptanceOptText: '喜歡', cats: [cat])],
        notes: [AcceptanceNoteLine(cat: cat, note: longNote)]
      )
    );

    final Finder lower = inkOf(textInCard(longNote));
    final Finder name = find.descendant(of: lower, matching: find.text(longName));
    expect(tester.widget<Text>(name).maxLines, equals(1));
    expect(tester.widget<Text>(name).overflow, equals(TextOverflow.ellipsis));
    expect(tester.getSize(name).width, lessThanOrEqualTo(56));

    final Text note = tester.widget<Text>(textInCard(longNote));
    expect(note.maxLines, equals(1));
    expect(note.overflow, equals(TextOverflow.ellipsis));
    expect(tester.takeException(), isNull);
  });
}

void testCallbacks() {
  final Cat catA = testCat(1, '貓A');
  final FeedSummaryData data = testData(
    groups: [AcceptanceGroup(acceptanceOptText: '喜歡', cats: [catA])],
    notes: [AcceptanceNoteLine(cat: catA, note: '吃得很快')]
  );

  testWidgets('點飼料區塊會呼叫 onTap', (tester) async {
    int tapCount = 0;
    await pumpFeedSummaryCard(tester, data: data, onTap: () => tapCount++);

    await tester.tap(textInCard('飼料A'));
    await tester.pump();

    expect(tapCount, equals(1));
  });

  testWidgets('點接受度區域的上段（膠囊）會呼叫 onTap', (tester) async {
    int tapCount = 0;
    await pumpFeedSummaryCard(tester, data: data, onTap: () => tapCount++);

    await tester.tap(inkOf(find.descendant(of: inkOf(textInCard('喜歡')), matching: find.text('貓A'))));
    await tester.pump();

    expect(tapCount, equals(1));
  });

  testWidgets('點接受度區域的下段會呼叫 onTap', (tester) async {
    int tapCount = 0;
    await pumpFeedSummaryCard(tester, data: data, onTap: () => tapCount++);

    await tester.tap(textInCard('吃得很快'));
    await tester.pump();

    expect(tapCount, equals(1));
  });
}
