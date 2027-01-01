import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/api/cat_api.dart';
import 'package:meowlog/models/cat.dart';
import 'package:meowlog/providers/api_providers.dart';
import 'package:meowlog/screens/cat_overview_screen.dart';
import 'package:meowlog/screens/cat_profile_screen.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/add_cat_button.dart';
import 'package:meowlog/widgets/add_cat_card.dart';
import 'package:meowlog/widgets/cat_summary_card.dart';
import 'package:meowlog/widgets/load_error_view.dart';

import '../fakes/fake_cat_api.dart';

void main() {
  group('screens/cat_overview_screen', () {
    testLoading();
    testAppBar();
    testContent();
    testEmpty();
    testListUpdate();
    testNavigation();
    testArchived();
    testLoadError();
  });
}

Cat activeCat(int catID, String name) => Cat(catID: catID, name: name, isArchived: false);
Cat archivedCat(int catID, String name) => Cat(catID: catID, name: name, isArchived: true);

Future<void> pumpCatOverviewScreen(WidgetTester tester, FakeCatApi api) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [catApiProvider.overrideWithValue(api)],
      retry: (retryCount, error) => null,
      child: MaterialApp(
        theme: lightTheme,
        home: const CatOverviewScreen()
      )
    )
  );
}

// 已封存的貓是 push 進來的子畫面：從測試用的上一頁 push，才能驗證「回到上一頁」
Future<void> pumpArchivedScreen(WidgetTester tester, FakeCatApi api) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [catApiProvider.overrideWithValue(api)],
      retry: (retryCount, error) => null,
      child: MaterialApp(
        theme: lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CatOverviewScreen(isArchived: true))
                ),
                child: const Text('上一頁')
              )
            )
          )
        )
      )
    )
  );

  await tester.tap(find.text('上一頁'));
  await tester.pumpAndSettle();
}

// 送給最近一次 watchList 的 Stream（進入已封存的貓之後，就是已封存的貓那一頁）
Future<void> emitCats(WidgetTester tester, FakeCatApi api, List<Cat> cats) async {
  api.listControllers.last.add(cats);
  await tester.pumpAndSettle();
}

Future<void> emitError(WidgetTester tester, FakeCatApi api, ApiErrorCode code) async {
  api.listControllers.last.addError(ApiException(code));
  await tester.pumpAndSettle();
}

Finder findAppBarText(String text) {
  return find.descendant(of: find.byType(AppBar), matching: find.text(text));
}

Finder findCatCard(String name) {
  return find.widgetWithText(CatSummaryCard, name);
}

Future<void> openMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip('更多選項'));
  await tester.pumpAndSettle();
}

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void expectNoContent() {
  expect(find.byType(CatSummaryCard), findsNothing);
  expect(find.byType(AddCatCard), findsNothing);
  expect(find.byType(AddCatButton), findsNothing);
  expect(find.byType(LoadErrorView), findsNothing);
}

void testLoading() {
  testWidgets('以 isArchived: false 呼叫 watchList', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);

    expect(api.watchListCalls, equals([false]));
  });

  testWidgets('讀取中：標題列與 more_vert 照常顯示，內容區留白', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);

    expect(findAppBarText('貓咪'), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsOneWidget);
    expectNoContent();
  });
}

void testAppBar() {
  testWidgets('標題為「貓咪」，右側有 more_vert（tooltip「更多選項」）', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);
    await emitCats(tester, api, [activeCat(1, '貓A')]);

    expect(findAppBarText('貓咪'), findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.byIcon(Icons.more_vert)), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('more_vert 選單只有「已封存的貓」一項', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);
    await emitCats(tester, api, [activeCat(1, '貓A')]);

    await openMenu(tester);

    expect(find.byWidgetPredicate((widget) => widget is PopupMenuItem), findsOneWidget);
    expect(find.text('已封存的貓'), findsOneWidget);
  });

  testWidgets('不顯示浮動按鈕', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);
    await emitCats(tester, api, [activeCat(1, '貓A')]);

    expect(find.byType(FloatingActionButton), findsNothing);
  });
}

void testContent() {
  testWidgets('每隻貓一張卡片，最後一張是新增卡片；不顯示 inventory_2 與空狀態按鈕', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);
    await emitCats(tester, api, [activeCat(1, '貓A'), activeCat(2, '貓B'), activeCat(3, '貓C')]);

    expect(find.byType(CatSummaryCard), findsNWidgets(3));
    expect(findCatCard('貓A'), findsOneWidget);
    expect(findCatCard('貓B'), findsOneWidget);
    expect(findCatCard('貓C'), findsOneWidget);
    expect(find.byType(AddCatCard), findsOneWidget);
    expect(find.byIcon(Icons.inventory_2), findsNothing);
    expect(find.byType(AddCatButton), findsNothing);
  });

  testWidgets('2 欄排列，依送出的順序：貓A 貓B／貓C 新增卡片', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);
    await emitCats(tester, api, [activeCat(1, '貓A'), activeCat(2, '貓B'), activeCat(3, '貓C')]);

    final Rect a = tester.getRect(findCatCard('貓A'));
    final Rect b = tester.getRect(findCatCard('貓B'));
    final Rect c = tester.getRect(findCatCard('貓C'));
    final Rect add = tester.getRect(find.byType(AddCatCard));

    expect(b.top, equals(a.top));
    expect(b.left, greaterThan(a.left));
    expect(c.left, equals(a.left));
    expect(c.top, greaterThan(a.top));
    expect(add.top, equals(c.top));
    expect(add.left, equals(b.left));
  });

  testWidgets('新增卡片單獨在一列時，仍和貓咪卡片同尺寸', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);
    await emitCats(tester, api, [activeCat(1, '貓A'), activeCat(2, '貓B')]);

    expect(tester.getSize(find.byType(AddCatCard)), equals(tester.getSize(findCatCard('貓A'))));
  });
}

void testEmpty() {
  testWidgets('沒有貓：內容區正中央只有新增貓咪按鈕，more_vert 照常顯示', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);
    await emitCats(tester, api, []);

    expect(find.byType(AddCatButton), findsOneWidget);
    expect(find.byType(AddCatCard), findsNothing);
    expect(find.byType(CatSummaryCard), findsNothing);
    expect(find.byTooltip('更多選項'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);

    final Rect appBar = tester.getRect(find.byType(AppBar));
    final Rect scaffold = tester.getRect(find.byType(Scaffold));
    final Offset button = tester.getCenter(find.byType(AddCatButton));
    expect(button.dx, moreOrLessEquals(scaffold.center.dx));
    expect(button.dy, moreOrLessEquals((appBar.bottom + scaffold.bottom) / 2));
  });
}

// 從個人頁返回時，列表依監看到的資料反映新增、改名、封存、刪除
void testListUpdate() {
  testWidgets('列表變動時跟著更新：新增、改名、移除', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);

    await emitCats(tester, api, [activeCat(1, '貓A')]);
    expect(find.byType(CatSummaryCard), findsOneWidget);

    await emitCats(tester, api, [activeCat(1, '貓A'), activeCat(2, '貓B')]);
    expect(find.byType(CatSummaryCard), findsNWidgets(2));

    await emitCats(tester, api, [activeCat(1, '小A'), activeCat(2, '貓B')]);
    expect(findCatCard('小A'), findsOneWidget);
    expect(findCatCard('貓A'), findsNothing);

    await emitCats(tester, api, [activeCat(2, '貓B')]);
    expect(find.byType(CatSummaryCard), findsOneWidget);
    expect(findCatCard('小A'), findsNothing);
  });

  testWidgets('最後一隻貓移除後切換成空狀態', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);

    await emitCats(tester, api, [activeCat(1, '貓A')]);
    expect(find.byType(AddCatCard), findsOneWidget);
    expect(find.byType(AddCatButton), findsNothing);

    await emitCats(tester, api, []);
    expect(find.byType(CatSummaryCard), findsNothing);
    expect(find.byType(AddCatCard), findsNothing);
    expect(find.byType(AddCatButton), findsOneWidget);
  });
}

void testNavigation() {
  testWidgets('點貓咪卡片：push 這隻貓的個人頁（檢視模式），按返回回到總覽', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);
    await emitCats(tester, api, [activeCat(1, '貓A'), activeCat(2, '貓B')]);

    await tapAndSettle(tester, findCatCard('貓B'));

    expect(find.byType(CatProfileScreen), findsOneWidget);
    expect(findAppBarText('詳細資訊'), findsOneWidget);
    expect(api.watchViewCalls, equals([2]));

    await tapAndSettle(tester, find.byType(BackButton));

    expect(find.byType(CatProfileScreen), findsNothing);
    expect(findAppBarText('貓咪'), findsOneWidget);
  });

  testWidgets('點新增卡片：push 個人頁的新增模式', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);
    await emitCats(tester, api, [activeCat(1, '貓A')]);

    await tapAndSettle(tester, find.byType(AddCatCard));

    expect(find.byType(CatProfileScreen), findsOneWidget);
    expect(findAppBarText('新增貓咪'), findsOneWidget);
    expect(api.watchViewCalls, isEmpty);
  });

  testWidgets('點空狀態的按鈕：push 個人頁的新增模式', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);
    await emitCats(tester, api, []);

    await tapAndSettle(tester, find.byType(AddCatButton));

    expect(find.byType(CatProfileScreen), findsOneWidget);
    expect(findAppBarText('新增貓咪'), findsOneWidget);
    expect(api.watchViewCalls, isEmpty);
  });

  testWidgets('選單「已封存的貓」：push 已封存的貓，以 isArchived: true 呼叫 watchList；按返回回到總覽', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);
    await emitCats(tester, api, [activeCat(1, '貓A')]);

    await openMenu(tester);
    await tapAndSettle(tester, find.text('已封存的貓'));

    expect(findAppBarText('已封存的貓'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(api.watchListCalls, equals([false, true]));

    await tapAndSettle(tester, find.byType(BackButton));

    expect(findAppBarText('貓咪'), findsOneWidget);
    expect(findAppBarText('已封存的貓'), findsNothing);
    expect(findCatCard('貓A'), findsOneWidget);
  });
}

void testArchived() {
  testWidgets('以 isArchived: true 呼叫 watchList', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpArchivedScreen(tester, api);

    expect(api.watchListCalls, equals([true]));
  });

  testWidgets('讀取中：標題「已封存的貓」與返回鍵，沒有 more_vert，內容區留白', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpArchivedScreen(tester, api);

    expect(findAppBarText('已封存的貓'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsNothing);
    expectNoContent();
  });

  testWidgets('每張卡片右上角有 inventory_2，沒有新增卡片', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpArchivedScreen(tester, api);
    await emitCats(tester, api, [archivedCat(4, '貓D'), archivedCat(5, '貓E')]);

    expect(find.byType(CatSummaryCard), findsNWidgets(2));
    expect(find.descendant(of: findCatCard('貓D'), matching: find.byIcon(Icons.inventory_2)), findsOneWidget);
    expect(find.descendant(of: findCatCard('貓E'), matching: find.byIcon(Icons.inventory_2)), findsOneWidget);
    expect(find.byType(AddCatCard), findsNothing);
    expect(find.byTooltip('更多選項'), findsNothing);
  });

  testWidgets('沒有已封存的貓：顯示「沒有已封存的貓」，沒有按鈕', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpArchivedScreen(tester, api);
    await emitCats(tester, api, []);

    expect(find.text('沒有已封存的貓'), findsOneWidget);
    expect(find.byType(AddCatButton), findsNothing);
    expect(find.byType(AddCatCard), findsNothing);
  });

  testWidgets('取消封存後，這隻貓從列表消失', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpArchivedScreen(tester, api);

    await emitCats(tester, api, [archivedCat(4, '貓D')]);
    expect(findCatCard('貓D'), findsOneWidget);

    await emitCats(tester, api, []);
    expect(findCatCard('貓D'), findsNothing);
    expect(find.text('沒有已封存的貓'), findsOneWidget);
  });

  testWidgets('點卡片：push 這隻貓的個人頁', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpArchivedScreen(tester, api);
    await emitCats(tester, api, [archivedCat(4, '貓D')]);

    await tapAndSettle(tester, findCatCard('貓D'));

    expect(find.byType(CatProfileScreen), findsOneWidget);
    expect(api.watchViewCalls, equals([4]));
  });

  testWidgets('按返回回到上一頁', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpArchivedScreen(tester, api);
    await emitCats(tester, api, [archivedCat(4, '貓D')]);

    await tapAndSettle(tester, find.byType(BackButton));

    expect(find.byType(CatOverviewScreen), findsNothing);
    expect(find.text('上一頁'), findsOneWidget);
  });

  testWidgets('讀取失敗：顯示 LoadErrorView', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpArchivedScreen(tester, api);
    await emitError(tester, api, CommonErrorCode.internal);

    expect(find.byType(LoadErrorView), findsOneWidget);
    expect(find.text('沒有已封存的貓'), findsNothing);
  });
}

void testLoadError() {
  testWidgets('讀取失敗（internal）：顯示 LoadErrorView，more_vert 照常顯示，不跳 SnackBar', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);
    await emitError(tester, api, CommonErrorCode.internal);

    expect(find.byType(LoadErrorView), findsOneWidget);
    expect(find.byType(CatSummaryCard), findsNothing);
    expect(find.byType(AddCatButton), findsNothing);
    expect(find.byTooltip('更多選項'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('讀取失敗後不自動重試；按「重試」才重新訂閱', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);
    await emitError(tester, api, CommonErrorCode.internal);

    expect(api.watchListCalls.length, equals(1));

    await tester.pump(const Duration(seconds: 1));
    expect(api.watchListCalls.length, equals(1));

    await tapAndSettle(tester, find.widgetWithText(OutlinedButton, '重試'));
    expect(api.watchListCalls, equals([false, false]));

    await emitCats(tester, api, [activeCat(1, '貓A')]);
    expect(find.byType(LoadErrorView), findsNothing);
    expect(findCatCard('貓A'), findsOneWidget);
  });

  testWidgets('已有資料後讀取失敗，也顯示 LoadErrorView', (tester) async {
    final FakeCatApi api = FakeCatApi();
    await pumpCatOverviewScreen(tester, api);
    await emitCats(tester, api, [activeCat(1, '貓A')]);
    expect(findCatCard('貓A'), findsOneWidget);

    await emitError(tester, api, CommonErrorCode.internal);

    expect(find.byType(LoadErrorView), findsOneWidget);
    expect(find.byType(CatSummaryCard), findsNothing);
    expect(find.byType(AddCatCard), findsNothing);
  });
}
