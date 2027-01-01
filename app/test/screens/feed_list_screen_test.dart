import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/api/cat_api.dart';
import 'package:meowlog/constants/feed_status.dart';
import 'package:meowlog/models/cat.dart';
import 'package:meowlog/models/feed.dart';
import 'package:meowlog/models/feed_acceptance.dart';
import 'package:meowlog/providers/api_providers.dart';
import 'package:meowlog/screens/feed_detail_screen.dart';
import 'package:meowlog/screens/feed_list_screen.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/feed_summary_card.dart';
import 'package:meowlog/widgets/load_error_view.dart';

import '../fakes/fake_care_dimension_api.dart';
import '../fakes/fake_cat_api.dart';
import '../fakes/fake_feed_acceptance_api.dart';
import '../fakes/fake_feed_api.dart';

void main() {
  group('screens/feed_list_screen', () {
    testLoading();
    testAppBar();
    testContent();
    testListUpdate();
    testEmpty();
    testNavigation();
    testStock();
    testHistory();
    testLoadError();
  });
}

// 這個畫面用到的三個假 api，以及導覽到飼料詳細頁時用到的 CareDimensionApi
class Fakes {
  final FakeFeedApi feedApi = FakeFeedApi();
  final FakeFeedAcceptanceApi acceptanceApi = FakeFeedAcceptanceApi();
  final FakeCatApi catApi = FakeCatApi();
  final FakeCareDimensionApi careDimensionApi = FakeCareDimensionApi();
}

Feed currentFeed(int feedID, String foodName) => Feed(feedID: feedID, foodName: foodName, startDate: DateTime(2026, 10, 1));
Feed stockFeed(int feedID, String foodName) => Feed(feedID: feedID, foodName: foodName);
Feed historyFeed(int feedID, String foodName) => Feed(feedID: feedID, foodName: foodName, startDate: DateTime(2026, 9, 1), endDate: DateTime(2026, 9, 30));
Cat cat(int catID, String name) => Cat(catID: catID, name: name, isArchived: false);
FeedAcceptance acceptance(int feedAcptID, {required int feedID, required int catID, required String text}) {
  return FeedAcceptance(feedAcptID: feedAcptID, feedID: feedID, catID: catID, acceptanceOptText: text);
}

Widget buildApp(Fakes fakes, Widget home) {
  return ProviderScope(
    overrides: [
      feedApiProvider.overrideWithValue(fakes.feedApi),
      feedAcceptanceApiProvider.overrideWithValue(fakes.acceptanceApi),
      catApiProvider.overrideWithValue(fakes.catApi),
      careDimensionApiProvider.overrideWithValue(fakes.careDimensionApi)
    ],
    retry: (retryCount, error) => null,
    child: MaterialApp(
      theme: lightTheme,
      home: home
    )
  );
}

Future<void> pumpFeedListScreen(WidgetTester tester, Fakes fakes) async {
  await tester.pumpWidget(buildApp(fakes, const FeedListScreen()));
}

// 囤糧、歷史紀錄是 push 進來的子畫面：從測試用的上一頁 push，才能驗證「回到上一頁」
Future<void> pumpSubScreen(WidgetTester tester, Fakes fakes, FeedStatus status) async {
  await tester.pumpWidget(
    buildApp(
      fakes,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => FeedListScreen(status: status))
              ),
              child: const Text('上一頁')
            )
          )
        )
      )
    )
  );

  await tester.tap(find.text('上一頁'));
  await tester.pumpAndSettle();
}

// 送給最近一次 watchList 的 Stream
Future<void> emitFeeds(WidgetTester tester, Fakes fakes, FeedStatus status, List<Feed> feeds) async {
  fakes.feedApi.listControllers[status]!.last.add(feeds);
  await tester.pumpAndSettle();
}

Future<void> emitAcceptances(WidgetTester tester, Fakes fakes, List<FeedAcceptance> acceptances) async {
  fakes.acceptanceApi.listControllers.last.add(acceptances);
  await tester.pumpAndSettle();
}

Future<void> emitCats(WidgetTester tester, Fakes fakes, List<Cat> cats) async {
  fakes.catApi.listControllers.last.add(cats);
  await tester.pumpAndSettle();
}

// 這個畫面監看的每一份資料都送出；沒有傳入的送空列表
Future<void> emitLoaded(WidgetTester tester, Fakes fakes, {
  List<Feed> current = const [],
  List<Feed> stock = const [],
  List<Feed> history = const [],
  List<FeedAcceptance> acceptances = const [],
  List<Cat> cats = const []
}) async {
  final Map<FeedStatus, List<Feed>> feedsByStatus = {
    FeedStatus.current: current,
    FeedStatus.stock: stock,
    FeedStatus.history: history
  };
  for (final FeedStatus watched in fakes.feedApi.listControllers.keys) {
    fakes.feedApi.listControllers[watched]!.last.add(feedsByStatus[watched]!);
  }
  fakes.acceptanceApi.listControllers.last.add(acceptances);
  fakes.catApi.listControllers.last.add(cats);
  await tester.pumpAndSettle();
}

Future<void> emitError(WidgetTester tester, Fakes fakes, void Function(ApiException error) addError) async {
  addError(ApiException(CommonErrorCode.internal));
  await tester.pumpAndSettle();
}

Finder findAppBarText(String text) {
  return find.descendant(of: find.byType(AppBar), matching: find.text(text));
}

Finder findFeedCard(String foodName) {
  return find.widgetWithText(FeedSummaryCard, foodName);
}

Future<void> openMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip('更多選項'));
  await tester.pumpAndSettle();
}

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

FeedDetailScreen detailScreen(WidgetTester tester) {
  return tester.widget<FeedDetailScreen>(find.byType(FeedDetailScreen));
}

void expectNoContent() {
  expect(find.byType(FeedSummaryCard), findsNothing);
  expect(find.byType(LoadErrorView), findsNothing);
  expect(find.textContaining('目前沒有'), findsNothing);
}

void testLoading() {
  testWidgets('首頁監看三種分類的飼料、所有接受度與未封存的貓', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);

    expect(fakes.feedApi.watchListCalls, unorderedEquals([FeedStatus.stock, FeedStatus.current, FeedStatus.history]));
    expect(fakes.acceptanceApi.watchListCalls, equals([null]));
    expect(fakes.catApi.watchListCalls, equals([false]));
  });

  testWidgets('讀取中：標題列、add 與 more_vert 照常顯示，內容區留白', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);

    expect(findAppBarText('飼料'), findsOneWidget);
    expect(find.byTooltip('新增飼料'), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsOneWidget);
    expectNoContent();
  });

  testWidgets('還有一份資料沒收到時仍是讀取中', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);

    await emitFeeds(tester, fakes, FeedStatus.current, [currentFeed(1, '飼料A')]);
    await emitFeeds(tester, fakes, FeedStatus.stock, []);
    await emitFeeds(tester, fakes, FeedStatus.history, []);
    expectNoContent();

    await emitAcceptances(tester, fakes, []);
    expectNoContent();

    await emitCats(tester, fakes, []);
    expect(findFeedCard('飼料A'), findsOneWidget);
  });
}

void testAppBar() {
  testWidgets('首頁：標題「飼料」，右側有 add 與 more_vert，沒有返回鍵', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitLoaded(tester, fakes, current: [currentFeed(1, '飼料A')]);

    expect(findAppBarText('飼料'), findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.byIcon(Icons.add)), findsOneWidget);
    expect(find.byTooltip('新增飼料'), findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.byIcon(Icons.more_vert)), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('more_vert 選單有「囤糧」「歷史紀錄」兩項', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitLoaded(tester, fakes, current: [currentFeed(1, '飼料A')]);

    await openMenu(tester);

    expect(find.byWidgetPredicate((widget) => widget is PopupMenuItem), findsNWidgets(2));
    expect(find.text('囤糧'), findsOneWidget);
    expect(find.text('歷史紀錄'), findsOneWidget);
  });

  testWidgets('不顯示浮動按鈕', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitLoaded(tester, fakes, current: [currentFeed(1, '飼料A')]);

    expect(find.byType(FloatingActionButton), findsNothing);
  });
}

void testContent() {
  testWidgets('每款飼料一張卡片，依送出的順序由上到下排列', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitLoaded(tester, fakes, current: [currentFeed(3, '飼料C'), currentFeed(1, '飼料A'), currentFeed(2, '飼料B')]);

    expect(find.byType(FeedSummaryCard), findsNWidgets(3));

    final Rect c = tester.getRect(findFeedCard('飼料C'));
    final Rect a = tester.getRect(findFeedCard('飼料A'));
    final Rect b = tester.getRect(findFeedCard('飼料B'));
    expect(a.top, greaterThan(c.top));
    expect(b.top, greaterThan(a.top));
    expect(a.left, equals(c.left));
    expect(b.left, equals(c.left));
  });

  testWidgets('首頁只列正在食用的飼料，不列囤糧與歷史', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitLoaded(
      tester,
      fakes,
      current: [currentFeed(1, '飼料A')],
      stock: [stockFeed(2, '囤糧B')],
      history: [historyFeed(3, '歷史C')]
    );

    expect(find.byType(FeedSummaryCard), findsOneWidget);
    expect(findFeedCard('飼料A'), findsOneWidget);
    expect(findFeedCard('囤糧B'), findsNothing);
    expect(findFeedCard('歷史C'), findsNothing);
  });

  // 已封存的貓不在 CatApi.watchList(isArchived: false) 的結果裡；畫面把三份資料交給 buildFeedSummaryData()
  testWidgets('卡片列出接受度；接受度的貓不在貓列表裡時，不列出牠', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitLoaded(
      tester,
      fakes,
      current: [currentFeed(1, '飼料A')],
      acceptances: [
        acceptance(1, feedID: 1, catID: 1, text: '喜歡'),
        acceptance(2, feedID: 1, catID: 2, text: '喜歡')
      ],
      cats: [cat(1, '貓A')]
    );

    expect(find.descendant(of: findFeedCard('飼料A'), matching: find.text('貓A')), findsOneWidget);
    expect(find.descendant(of: findFeedCard('飼料A'), matching: find.text('喜歡')), findsOneWidget);
    expect(find.text('貓B'), findsNothing);
  });
}

// 從飼料詳細頁返回時，列表依監看到的資料反映新增、修改、刪除與評分
void testListUpdate() {
  testWidgets('飼料列表變動時跟著更新：新增、移除', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);

    await emitLoaded(tester, fakes, current: [currentFeed(1, '飼料A')]);
    expect(find.byType(FeedSummaryCard), findsOneWidget);

    await emitFeeds(tester, fakes, FeedStatus.current, [currentFeed(2, '飼料B'), currentFeed(1, '飼料A')]);
    expect(find.byType(FeedSummaryCard), findsNWidgets(2));
    expect(findFeedCard('飼料B'), findsOneWidget);

    await emitFeeds(tester, fakes, FeedStatus.current, [currentFeed(2, '飼料B')]);
    expect(find.byType(FeedSummaryCard), findsOneWidget);
    expect(findFeedCard('飼料A'), findsNothing);
  });

  testWidgets('接受度送出新資料時，卡片以最新的組合顯示', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitLoaded(tester, fakes, current: [currentFeed(1, '飼料A')], cats: [cat(1, '貓A')]);

    expect(findFeedCard('飼料A'), findsOneWidget);
    expect(find.text('貓A'), findsNothing);

    await emitAcceptances(tester, fakes, [acceptance(1, feedID: 1, catID: 1, text: '喜歡')]);

    expect(findFeedCard('飼料A'), findsOneWidget);
    expect(find.descendant(of: findFeedCard('飼料A'), matching: find.text('貓A')), findsOneWidget);
  });

  testWidgets('最後一款正在食用的飼料移除後切換成空狀態', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);

    await emitLoaded(tester, fakes, current: [currentFeed(1, '飼料A')]);
    expect(findFeedCard('飼料A'), findsOneWidget);

    await emitFeeds(tester, fakes, FeedStatus.current, []);
    expect(find.byType(FeedSummaryCard), findsNothing);
    expect(find.textContaining('目前沒有任何飼料'), findsOneWidget);
  });
}

// WidgetSpan 在 Text.rich 的純文字裡是 U+FFFC；比對整段文字，也就確認了 add 前後沒有空格
const String _iconPlaceholder = '\u{FFFC}';

Finder findInlineAddIcon() {
  return find.descendant(of: find.textContaining('點右上角的'), matching: find.byIcon(Icons.add));
}

void testEmpty() {
  testWidgets('首頁沒有正在食用、有囤糧：文字與「查看囤糧」按鈕', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitLoaded(tester, fakes, stock: [stockFeed(1, '囤糧A')], history: [historyFeed(2, '歷史B')]);

    expect(find.text('目前沒有正在食用的飼料'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '查看囤糧'), findsOneWidget);
    expect(find.byType(FeedSummaryCard), findsNothing);
    expect(find.byTooltip('更多選項'), findsOneWidget);

    final Rect text = tester.getRect(find.text('目前沒有正在食用的飼料'));
    final Rect button = tester.getRect(find.widgetWithText(OutlinedButton, '查看囤糧'));
    expect(button.top, greaterThan(text.bottom));
  });

  testWidgets('首頁沒有正在食用、沒有囤糧、有歷史：只有文字，沒有按鈕', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitLoaded(tester, fakes, history: [historyFeed(1, '歷史A')]);

    expect(find.text('目前沒有正在食用的飼料'), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(findInlineAddIcon(), findsNothing);
  });

  testWidgets('首頁完全沒有飼料：文字裡有行內的 add，顯示在內容區正中央', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitLoaded(tester, fakes);

    const String message = '目前沒有任何飼料，點右上角的$_iconPlaceholder新增';
    expect(find.text(message), findsOneWidget);
    expect(findInlineAddIcon(), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.text('目前沒有正在食用的飼料'), findsNothing);

    final Rect appBar = tester.getRect(find.byType(AppBar));
    final Rect scaffold = tester.getRect(find.byType(Scaffold));
    final Offset center = tester.getCenter(find.text(message));
    expect(center.dx, moreOrLessEquals(scaffold.center.dx));
    expect(center.dy, moreOrLessEquals((appBar.bottom + scaffold.bottom) / 2));
  });

  testWidgets('囤糧沒有資料：文字裡有行內的 add', (tester) async {
    final Fakes fakes = Fakes();
    await pumpSubScreen(tester, fakes, FeedStatus.stock);
    await emitLoaded(tester, fakes);

    expect(find.text('目前沒有囤糧，點右上角的$_iconPlaceholder新增'), findsOneWidget);
    expect(findInlineAddIcon(), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
  });

  testWidgets('歷史紀錄沒有資料：「目前沒有歷史紀錄」', (tester) async {
    final Fakes fakes = Fakes();
    await pumpSubScreen(tester, fakes, FeedStatus.history);
    await emitLoaded(tester, fakes);

    expect(find.text('目前沒有歷史紀錄'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
  });
}

void testNavigation() {
  testWidgets('點卡片：push 這款飼料的詳細頁（檢視模式），按返回回到首頁', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitLoaded(tester, fakes, current: [currentFeed(2, '飼料B'), currentFeed(1, '飼料A')]);

    await tapAndSettle(tester, findFeedCard('飼料A'));

    expect(find.byType(FeedDetailScreen), findsOneWidget);
    expect(findAppBarText('詳細資訊'), findsOneWidget);
    expect(detailScreen(tester).feedID, equals(1));

    await tapAndSettle(tester, find.byType(BackButton));

    expect(find.byType(FeedDetailScreen), findsNothing);
    expect(findAppBarText('飼料'), findsOneWidget);
  });

  testWidgets('點 add：push 詳細頁的新增模式', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitLoaded(tester, fakes, current: [currentFeed(1, '飼料A')]);

    await tapAndSettle(tester, find.byTooltip('新增飼料'));

    expect(find.byType(FeedDetailScreen), findsOneWidget);
    expect(findAppBarText('新增飼料'), findsOneWidget);
    expect(detailScreen(tester).feedID, isNull);
  });

  // 囤糧與首頁在同一個 ProviderScope 裡共用 _feedListProvider(FeedStatus.stock)，
  // 所以不會再呼叫 watchList，直接顯示首頁已經收到的囤糧
  testWidgets('選單「囤糧」：push 囤糧，顯示已收到的囤糧；按返回回到首頁', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitLoaded(tester, fakes, current: [currentFeed(1, '飼料A')], stock: [stockFeed(2, '囤糧B')]);

    await openMenu(tester);
    await tapAndSettle(tester, find.text('囤糧'));

    expect(findAppBarText('囤糧'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(findFeedCard('囤糧B'), findsOneWidget);
    expect(findFeedCard('飼料A'), findsNothing);
    expect(fakes.feedApi.watchListCalls.length, equals(3));

    await tapAndSettle(tester, find.byType(BackButton));

    expect(findAppBarText('飼料'), findsOneWidget);
    expect(findAppBarText('囤糧'), findsNothing);
    expect(findFeedCard('飼料A'), findsOneWidget);
  });

  testWidgets('選單「歷史紀錄」：push 歷史紀錄，顯示已收到的歷史；按返回回到首頁', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitLoaded(tester, fakes, current: [currentFeed(1, '飼料A')], history: [historyFeed(3, '歷史C')]);

    await openMenu(tester);
    await tapAndSettle(tester, find.text('歷史紀錄'));

    expect(findAppBarText('歷史紀錄'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(findFeedCard('歷史C'), findsOneWidget);
    expect(findFeedCard('飼料A'), findsNothing);
    expect(fakes.feedApi.watchListCalls.length, equals(3));

    await tapAndSettle(tester, find.byType(BackButton));

    expect(findAppBarText('飼料'), findsOneWidget);
    expect(findAppBarText('歷史紀錄'), findsNothing);
  });

  testWidgets('點空狀態的「查看囤糧」：push 囤糧', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitLoaded(tester, fakes, stock: [stockFeed(2, '囤糧B')]);

    await tapAndSettle(tester, find.widgetWithText(OutlinedButton, '查看囤糧'));

    expect(findAppBarText('囤糧'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(findFeedCard('囤糧B'), findsOneWidget);
  });
}

void testStock() {
  testWidgets('只監看囤糧，以及所有接受度與未封存的貓', (tester) async {
    final Fakes fakes = Fakes();
    await pumpSubScreen(tester, fakes, FeedStatus.stock);

    expect(fakes.feedApi.watchListCalls, equals([FeedStatus.stock]));
    expect(fakes.acceptanceApi.watchListCalls, equals([null]));
    expect(fakes.catApi.watchListCalls, equals([false]));
  });

  testWidgets('讀取中：標題「囤糧」、返回鍵與 add，沒有 more_vert，內容區留白', (tester) async {
    final Fakes fakes = Fakes();
    await pumpSubScreen(tester, fakes, FeedStatus.stock);

    expect(findAppBarText('囤糧'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.byTooltip('新增飼料'), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsNothing);
    expectNoContent();
  });

  testWidgets('列出囤糧的卡片', (tester) async {
    final Fakes fakes = Fakes();
    await pumpSubScreen(tester, fakes, FeedStatus.stock);
    await emitLoaded(tester, fakes, stock: [stockFeed(2, '囤糧B'), stockFeed(1, '囤糧A')]);

    expect(find.byType(FeedSummaryCard), findsNWidgets(2));
    expect(findFeedCard('囤糧A'), findsOneWidget);
    expect(findFeedCard('囤糧B'), findsOneWidget);
  });

  testWidgets('點 add：push 詳細頁的新增模式', (tester) async {
    final Fakes fakes = Fakes();
    await pumpSubScreen(tester, fakes, FeedStatus.stock);
    await emitLoaded(tester, fakes, stock: [stockFeed(1, '囤糧A')]);

    await tapAndSettle(tester, find.byTooltip('新增飼料'));

    expect(find.byType(FeedDetailScreen), findsOneWidget);
    expect(detailScreen(tester).feedID, isNull);
  });

  testWidgets('點卡片：push 詳細頁的檢視模式', (tester) async {
    final Fakes fakes = Fakes();
    await pumpSubScreen(tester, fakes, FeedStatus.stock);
    await emitLoaded(tester, fakes, stock: [stockFeed(1, '囤糧A')]);

    await tapAndSettle(tester, findFeedCard('囤糧A'));

    expect(find.byType(FeedDetailScreen), findsOneWidget);
    expect(detailScreen(tester).feedID, equals(1));
  });

  testWidgets('按返回回到上一頁', (tester) async {
    final Fakes fakes = Fakes();
    await pumpSubScreen(tester, fakes, FeedStatus.stock);
    await emitLoaded(tester, fakes, stock: [stockFeed(1, '囤糧A')]);

    await tapAndSettle(tester, find.byType(BackButton));

    expect(find.byType(FeedListScreen), findsNothing);
    expect(find.text('上一頁'), findsOneWidget);
  });
}

void testHistory() {
  testWidgets('只監看歷史，以及所有接受度與未封存的貓', (tester) async {
    final Fakes fakes = Fakes();
    await pumpSubScreen(tester, fakes, FeedStatus.history);

    expect(fakes.feedApi.watchListCalls, equals([FeedStatus.history]));
    expect(fakes.acceptanceApi.watchListCalls, equals([null]));
    expect(fakes.catApi.watchListCalls, equals([false]));
  });

  testWidgets('讀取中：標題「歷史紀錄」與返回鍵，沒有 add 與 more_vert，內容區留白', (tester) async {
    final Fakes fakes = Fakes();
    await pumpSubScreen(tester, fakes, FeedStatus.history);

    expect(findAppBarText('歷史紀錄'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.byTooltip('新增飼料'), findsNothing);
    expect(find.byTooltip('更多選項'), findsNothing);
    expectNoContent();
  });

  testWidgets('列出歷史的卡片；點卡片 push 詳細頁的檢視模式', (tester) async {
    final Fakes fakes = Fakes();
    await pumpSubScreen(tester, fakes, FeedStatus.history);
    await emitLoaded(tester, fakes, history: [historyFeed(3, '歷史C')]);

    expect(findFeedCard('歷史C'), findsOneWidget);

    await tapAndSettle(tester, findFeedCard('歷史C'));

    expect(find.byType(FeedDetailScreen), findsOneWidget);
    expect(detailScreen(tester).feedID, equals(3));
  });
}

void testLoadError() {
  testWidgets('飼料讀取失敗：其他監看還沒收到資料，也顯示 LoadErrorView；more_vert 照常顯示，不跳 SnackBar', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitError(tester, fakes, fakes.feedApi.listControllers[FeedStatus.stock]!.last.addError);

    expect(find.byType(LoadErrorView), findsOneWidget);
    expect(find.byTooltip('新增飼料'), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('接受度讀取失敗：顯示 LoadErrorView', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitError(tester, fakes, fakes.acceptanceApi.listControllers.last.addError);

    expect(find.byType(LoadErrorView), findsOneWidget);
  });

  testWidgets('貓讀取失敗：顯示 LoadErrorView', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitError(tester, fakes, fakes.catApi.listControllers.last.addError);

    expect(find.byType(LoadErrorView), findsOneWidget);
  });

  testWidgets('讀取失敗後不自動重試；按「重試」重新訂閱首頁的所有監看', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitError(tester, fakes, fakes.catApi.listControllers.last.addError);

    await tester.pump(const Duration(seconds: 1));
    expect(fakes.feedApi.watchListCalls.length, equals(3));
    expect(fakes.acceptanceApi.watchListCalls.length, equals(1));
    expect(fakes.catApi.watchListCalls.length, equals(1));

    await tapAndSettle(tester, find.widgetWithText(OutlinedButton, '重試'));

    expect(
      fakes.feedApi.watchListCalls,
      unorderedEquals([FeedStatus.stock, FeedStatus.current, FeedStatus.history, FeedStatus.stock, FeedStatus.current, FeedStatus.history])
    );
    expect(fakes.acceptanceApi.watchListCalls, equals([null, null]));
    expect(fakes.catApi.watchListCalls, equals([false, false]));

    await emitLoaded(tester, fakes, current: [currentFeed(1, '飼料A')]);
    expect(find.byType(LoadErrorView), findsNothing);
    expect(findFeedCard('飼料A'), findsOneWidget);
  });

  testWidgets('囤糧按「重試」：重新訂閱囤糧、接受度與貓', (tester) async {
    final Fakes fakes = Fakes();
    await pumpSubScreen(tester, fakes, FeedStatus.stock);
    await emitError(tester, fakes, fakes.feedApi.listControllers[FeedStatus.stock]!.last.addError);

    await tapAndSettle(tester, find.widgetWithText(OutlinedButton, '重試'));

    expect(fakes.feedApi.watchListCalls, equals([FeedStatus.stock, FeedStatus.stock]));
    expect(fakes.acceptanceApi.watchListCalls, equals([null, null]));
    expect(fakes.catApi.watchListCalls, equals([false, false]));
  });

  testWidgets('已有資料後讀取失敗，也顯示 LoadErrorView', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedListScreen(tester, fakes);
    await emitLoaded(tester, fakes, current: [currentFeed(1, '飼料A')]);
    expect(findFeedCard('飼料A'), findsOneWidget);

    await emitError(tester, fakes, fakes.acceptanceApi.listControllers.last.addError);

    expect(find.byType(LoadErrorView), findsOneWidget);
    expect(find.byType(FeedSummaryCard), findsNothing);
  });
}
