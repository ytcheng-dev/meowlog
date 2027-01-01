import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/api/feed_acceptance_api.dart';
import 'package:meowlog/api/feed_api.dart';
import 'package:meowlog/constants/care_category.dart';
import 'package:meowlog/constants/care_dimension_code.dart';
import 'package:meowlog/constants/feed_status.dart';
import 'package:meowlog/models/cat.dart';
import 'package:meowlog/models/feed.dart';
import 'package:meowlog/models/feed_acceptance.dart';
import 'package:meowlog/providers/api_providers.dart';
import 'package:meowlog/screens/feed_detail_screen.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/acceptance_note_dialog.dart';
import 'package:meowlog/widgets/date_dialog.dart';
import 'package:meowlog/widgets/feed_acceptance_card.dart';
import 'package:meowlog/widgets/feed_basic_info_card.dart';
import 'package:meowlog/widgets/load_error_view.dart';
import 'package:meowlog/widgets/option_chip_group.dart';

import '../fakes/fake_care_dimension_api.dart';
import '../fakes/fake_cat_api.dart';
import '../fakes/fake_feed_acceptance_api.dart';
import '../fakes/fake_feed_api.dart';

void main() {
  group('screens/feed_detail_screen', () {
    testLoading();
    testAppBar();
    testContent();
    testEdit();
    testEndCurrentFeeds();
    testEditSave();
    testCreate();
    testLoadError();
    testDelete();
    testAcceptanceCard();
    testAcceptanceRating();
    testAcceptanceNote();
    testNavigation();
  });
}

// 日期對話框的範圍以今天計算，需要選日期的測試都固定在這一天
final DateTime _today = DateTime(2026, 10, 27);

const String _endCurrentFeedsText = '同時結束其他正在食用的飼料';

// 這個畫面用到的假 api
class Fakes {
  final FakeFeedApi feedApi = FakeFeedApi();
  final FakeCareDimensionApi careDimensionApi = FakeCareDimensionApi();
  final FakeFeedAcceptanceApi acceptanceApi = FakeFeedAcceptanceApi();
  final FakeCatApi catApi = FakeCatApi();
}

// 正在食用
Feed currentFeed() => Feed(feedID: 1, foodName: '飼料A', startDate: DateTime(2026, 10, 1));

// 所有欄位都有值
Feed fullFeed() => Feed(
  feedID: 1,
  foodName: '飼料B',
  startDate: DateTime(2026, 9, 1),
  endDate: DateTime(2026, 10, 1),
  feedGranuleOptText: '中',
  note: '備註B'
);

// 囤糧：只有品名
Feed stockFeed() => Feed(feedID: 1, foodName: '飼料C');

// 其他正在食用的飼料，開始日早於測試裡填上的開始日（10/15），勾選項會出現
List<Feed> earlierCurrentFeeds() => [Feed(feedID: 9, foodName: '飼料Z', startDate: DateTime(2026, 10, 1))];

// 從測試用的上一頁 push 待測畫面，才能驗證「回到上一頁」
Future<void> pumpFeedDetailScreen(WidgetTester tester, Fakes fakes, {required Widget screen}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        feedApiProvider.overrideWithValue(fakes.feedApi),
        careDimensionApiProvider.overrideWithValue(fakes.careDimensionApi),
        feedAcceptanceApiProvider.overrideWithValue(fakes.acceptanceApi),
        catApiProvider.overrideWithValue(fakes.catApi)
      ],
      retry: (retryCount, error) => null,
      child: MaterialApp(
        theme: lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen)),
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

// 檢視模式開啟，送出飼料的資料，以及空的接受度與貓
Future<void> pumpViewWithFeed(WidgetTester tester, Fakes fakes, Feed feed) async {
  await pumpFeedDetailScreen(tester, fakes, screen: FeedDetailScreen.view(feedID: feed.feedID));
  await emitFeed(tester, fakes, feed);
  await emitAcceptanceData(tester, fakes);
}

// 送給最近一次接受度與貓的 watchList。預設都是空的，給不涉及接受度卡片的測試使用
Future<void> emitAcceptanceData(WidgetTester tester, Fakes fakes, {List<FeedAcceptance> acceptances = const [], List<Cat> cats = const []}) async {
  fakes.acceptanceApi.listControllers.last.add(acceptances);
  fakes.catApi.listControllers.last.add(cats);
  await tester.pumpAndSettle();
}

Future<void> emitAcceptanceError(WidgetTester tester, Fakes fakes, ApiErrorCode code) async {
  fakes.acceptanceApi.listControllers.last.addError(ApiException(code));
  await tester.pumpAndSettle();
}

// 送給最近一次 watchView 的 Stream
Future<void> emitFeed(WidgetTester tester, Fakes fakes, Feed feed) async {
  fakes.feedApi.viewControllers.last.add(feed);
  await tester.pumpAndSettle();
}

Future<void> emitError(WidgetTester tester, Fakes fakes, ApiErrorCode code) async {
  fakes.feedApi.viewControllers.last.addError(ApiException(code));
  await tester.pumpAndSettle();
}

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> openMenu(WidgetTester tester) async {
  await tapAndSettle(tester, find.byTooltip('更多選項'));
}

Future<void> selectMenuItem(WidgetTester tester, String label) async {
  await openMenu(tester);
  await tapAndSettle(tester, find.text(label));
}

Finder findAlertDialogButton(String label) {
  return find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(TextButton, label));
}

// 以標籤找到卡片裡的欄位；標籤不符（例如多了「 *」）就找不到
Finder findField(String label) {
  return find.byWidgetPredicate((widget) => widget is TextField && widget.decoration?.labelText == label);
}

String fieldText(WidgetTester tester, String label) {
  return tester.widget<TextField>(findField(label)).controller!.text;
}

// 畫面傳給卡片的 foodNameFocusNode
FocusNode foodNameFocusNode(WidgetTester tester) {
  return tester.widget<TextField>(findField('品名 *')).focusNode!;
}

Finder findCardButton(IconData icon) {
  return find.descendant(of: find.byType(FeedBasicInfoCard), matching: find.widgetWithIcon(IconButton, icon));
}

bool isCardButtonEnabled(WidgetTester tester, IconData icon) {
  return tester.widget<IconButton>(findCardButton(icon)).onPressed != null;
}

Finder findChip(String text) {
  return find.descendant(of: find.byType(FeedBasicInfoCard), matching: find.widgetWithText(ChoiceChip, text));
}

Finder findEndCurrentFeeds() {
  return find.widgetWithText(CheckboxListTile, _endCurrentFeedsText);
}

bool? isEndCurrentFeedsChecked(WidgetTester tester) {
  return tester.widget<CheckboxListTile>(findEndCurrentFeeds()).value;
}

Future<void> tapEdit(WidgetTester tester) async {
  await tapAndSettle(tester, find.byTooltip('編輯'));
}

Future<void> tapSave(WidgetTester tester) async {
  await tapAndSettle(tester, find.byTooltip('儲存'));
}

Future<void> tapClose(WidgetTester tester) async {
  await tapAndSettle(tester, find.byTooltip('取消'));
}

Future<void> tapBack(WidgetTester tester) async {
  await tapAndSettle(tester, find.byType(BackButton));
}

Future<void> tapRetry(WidgetTester tester) async {
  await tapAndSettle(tester, find.widgetWithText(OutlinedButton, '重試'));
}

// enterText 會讓品名欄位取得焦點；先移開，才能驗證「游標移到品名欄位」
Future<void> clearFocus(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump();
}

// 點開始日開啟日期對話框，點目前月份的某一天，再按「確定」
Future<void> pickStartDay(WidgetTester tester, String day) async {
  await tester.tap(findField('開始日'), warnIfMissed: false);
  await tester.pumpAndSettle();
  await tapAndSettle(tester, find.descendant(of: find.byType(CalendarDatePicker), matching: find.text(day)));
  await tapAndSettle(tester, find.descendant(of: find.byType(DateDialog), matching: find.widgetWithText(TextButton, '確定')));
}

void expectViewMode() {
  expect(findField('品名'), findsOneWidget);
  expect(findCardButton(Icons.edit), findsOneWidget);
  expect(findCardButton(Icons.close), findsNothing);
  expect(findCardButton(Icons.check), findsNothing);
}

void expectEditMode() {
  expect(findField('品名 *'), findsOneWidget);
  expect(findCardButton(Icons.edit), findsNothing);
  expect(findCardButton(Icons.close), findsOneWidget);
  expect(findCardButton(Icons.check), findsOneWidget);
}

void expectCreateMode() {
  expectTitle('新增飼料');
  expect(findField('品名 *'), findsOneWidget);
  expect(findCardButton(Icons.check), findsOneWidget);
  expect(findCardButton(Icons.close), findsNothing);
  expect(findCardButton(Icons.edit), findsNothing);
}

void expectTitle(String title) {
  expect(find.descendant(of: find.byType(AppBar), matching: find.text(title)), findsOneWidget);
}

void expectLoadingContent() {
  expect(find.byType(FeedBasicInfoCard), findsNothing);
  expect(find.byType(LoadErrorView), findsNothing);
  expect(find.byTooltip('更多選項'), findsNothing);
}

void expectLoadError() {
  expect(find.byType(LoadErrorView), findsOneWidget);
  expect(find.byType(FeedBasicInfoCard), findsNothing);
  expect(find.byTooltip('更多選項'), findsNothing);
}

void expectOnDetailScreen() {
  expect(find.byType(FeedDetailScreen), findsOneWidget);
}

void expectBackToPreviousPage() {
  expect(find.byType(FeedDetailScreen), findsNothing);
  expect(find.text('上一頁'), findsOneWidget);
}

// 接受度卡片用的貓：小花、小黑未封存；阿橘已封存、有接受度；阿白已封存、沒有接受度也沒有備註
List<Cat> acceptanceCats() => [
  Cat(catID: 1, name: '小花', isArchived: false),
  Cat(catID: 2, name: '小黑', isArchived: false),
  Cat(catID: 3, name: '阿橘', isArchived: true),
  Cat(catID: 4, name: '阿白', isArchived: true)
];

// 小花：喜歡、有備註；小黑：未評價；阿橘：普通
List<FeedAcceptance> acceptanceRecords() => [
  FeedAcceptance(feedAcptID: 1, feedID: 1, catID: 1, acceptanceOptText: '喜歡', note: '備註花'),
  FeedAcceptance(feedAcptID: 2, feedID: 1, catID: 3, acceptanceOptText: '普通')
];

// 檢視模式開啟正在食用的飼料，送出接受度與貓，接受度卡片會出現
Future<void> pumpViewWithAcceptances(WidgetTester tester, Fakes fakes) async {
  await pumpFeedDetailScreen(tester, fakes, screen: FeedDetailScreen.view(feedID: currentFeed().feedID));
  await emitFeed(tester, fakes, currentFeed());
  await emitAcceptanceData(tester, fakes, acceptances: acceptanceRecords(), cats: acceptanceCats());
}

Finder findAcceptanceCard() => find.byType(FeedAcceptanceCard);

// 接受度卡片裡第 index 隻貓的晶片組
Finder findAcceptanceChipGroup(int index) {
  return find.descendant(of: findAcceptanceCard(), matching: find.byType(OptionChipGroup)).at(index);
}

Finder findAcceptanceChip(int index, String text) {
  return find.descendant(of: findAcceptanceChipGroup(index), matching: find.widgetWithText(ChoiceChip, text));
}

List<String?> acceptanceChipTexts(WidgetTester tester, int index, {bool selectedOnly = false}) {
  return tester
      .widgetList<ChoiceChip>(find.descendant(of: findAcceptanceChipGroup(index), matching: find.byType(ChoiceChip)))
      .where((chip) => !selectedOnly || chip.selected)
      .map((chip) => (chip.label as Text).data)
      .toList();
}

// 接受度卡片裡第 index 隻貓的備註列：標籤「備註」往上最近的 InkWell。
// 飼料資料卡片的備註欄位也有「備註」，所以限定在接受度卡片裡找
Finder findAcceptanceNoteRow(int index) {
  final Finder label = find.descendant(of: findAcceptanceCard(), matching: find.text('備註')).at(index);
  return find.ancestor(of: label, matching: find.byType(InkWell)).first;
}

Finder findNoteDialogButton(String label) {
  return find.descendant(of: find.byType(AcceptanceNoteDialog), matching: find.widgetWithText(TextButton, label));
}

// 接受度卡片在飼料資料卡片下方，可能超出測試的畫面，先捲到看得見再點
Future<void> tapInAcceptanceCard(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tapAndSettle(tester, finder);
}

void testLoading() {
  testWidgets('檢視模式：以 feedID 呼叫 watchView 與接受度的 watchList，監看全部的貓，讀取顆粒大小與接受度的面向與選項，不讀取正在食用的飼料', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.view(feedID: 1));

    expect(fakes.feedApi.watchViewCalls, equals([1]));
    expect(fakes.acceptanceApi.watchListCalls, equals([1]));
    // 參數 isArchived 是 null，包括已封存的貓
    expect(fakes.catApi.watchListCalls, equals([null]));
    // 兩個面向之間的順序不是規格，不比對順序
    expect(
      fakes.careDimensionApi.listCalls,
      unorderedEquals([
        (category: CareCategory.feed, code: CareDimensionCode.feedGranuleSize),
        (category: CareCategory.feed, code: CareDimensionCode.feedAcceptance)
      ])
    );
    expect(fakes.careDimensionApi.listOptionsCalls, unorderedEquals([2, 1]));
    expect(fakes.feedApi.listCalls, isEmpty);
  });

  testWidgets('囤糧：照樣監看接受度與貓', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, stockFeed());

    expect(fakes.acceptanceApi.watchListCalls, equals([1]));
    expect(fakes.catApi.watchListCalls, equals([null]));
    expect(find.byType(FeedBasicInfoCard), findsOneWidget);
  });

  testWidgets('兩份資料都還沒到：標題列照常顯示，內容區留白，不顯示 more_vert', (tester) async {
    final Fakes fakes = Fakes();
    fakes.careDimensionApi.listGate = Completer<void>();
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.view(feedID: 1));

    expectTitle('詳細資訊');
    expectLoadingContent();
  });

  testWidgets('飼料已到、顆粒大小的選項還在讀取：仍是讀取中，不顯示 more_vert；選項到了才顯示', (tester) async {
    final Fakes fakes = Fakes();
    final Completer<void> gate = Completer<void>();
    fakes.careDimensionApi.listGate = gate;
    await pumpViewWithFeed(tester, fakes, currentFeed());

    expectLoadingContent();

    gate.complete();
    await tester.pumpAndSettle();

    expect(find.byType(FeedBasicInfoCard), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsOneWidget);
  });

  testWidgets('選項已到、飼料還沒到：讀取中', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.view(feedID: 1));

    expect(fakes.careDimensionApi.listOptionsCalls, unorderedEquals([2, 1]));
    expectLoadingContent();
  });

  testWidgets('飼料與選項已到、接受度與貓還沒到：讀取中；接受度與貓到了才顯示', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.view(feedID: 1));
    await emitFeed(tester, fakes, currentFeed());

    expectLoadingContent();

    await emitAcceptanceData(tester, fakes);

    expect(find.byType(FeedBasicInfoCard), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsOneWidget);
  });

  testWidgets('兩份都到：顯示飼料資料卡片，欄位是飼料的資料', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, fullFeed());

    expect(find.byType(FeedBasicInfoCard), findsOneWidget);
    expect(find.byType(LoadErrorView), findsNothing);
    expectViewMode();
    expect(fieldText(tester, '品名'), equals('飼料B'));
    expect(fieldText(tester, '開始日'), equals('2026/09/01'));
    expect(fieldText(tester, '結束日'), equals('2026/10/01'));
    expect(fieldText(tester, '備註'), equals('備註B'));
    // 檢視時顆粒大小是文字；看不見的晶片不能點，以 hitTestable 排除
    expect(find.descendant(of: find.byType(FeedBasicInfoCard), matching: find.text('中')).hitTestable(), findsOneWidget);
  });
}

void testAppBar() {
  testWidgets('標題為「詳細資訊」，有資料時顯示 more_vert（tooltip「更多選項」）', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());

    expectTitle('詳細資訊');
    expect(find.descendant(of: find.byType(AppBar), matching: find.byIcon(Icons.more_vert)), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsOneWidget);
  });

  testWidgets('選單只有「刪除」', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());

    await openMenu(tester);

    final Finder menuItems = find.byWidgetPredicate((widget) => widget is PopupMenuItem);
    expect(menuItems, findsOneWidget);
    expect(find.descendant(of: menuItems, matching: find.text('刪除')), findsOneWidget);
  });
}

void testContent() {
  testWidgets('監看到的資料變動時，欄位跟著更新', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());

    expect(fieldText(tester, '品名'), equals('飼料A'));

    await emitFeed(tester, fakes, Feed(feedID: 1, foodName: '飼料A2', startDate: DateTime(2026, 10, 2)));

    expect(fieldText(tester, '品名'), equals('飼料A2'));
    expect(fieldText(tester, '開始日'), equals('2026/10/02'));
  });
}

void testEdit() {
  testWidgets('按 edit：標籤變成「品名 *」，出現 close 與 check、顆粒大小的晶片，隱藏 more_vert，讀取正在食用的飼料', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, fullFeed());

    expectViewMode();
    expect(find.byTooltip('更多選項'), findsOneWidget);
    expect(fakes.feedApi.listCalls, isEmpty);

    await tapEdit(tester);

    expectEditMode();
    expect(findField('品名'), findsNothing);
    expect(fieldText(tester, '品名 *'), equals('飼料B'));
    expect(findChip('大'), findsOneWidget);
    expect(findChip('中'), findsOneWidget);
    expect(findChip('小'), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsNothing);
    expectTitle('詳細資訊');
    expect(fakes.feedApi.listCalls, equals([FeedStatus.current]));
  });

  testWidgets('edit → close → edit：每次按 edit 都重新讀取正在食用的飼料', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());

    await tapEdit(tester);
    expect(fakes.feedApi.listCalls.length, equals(1));

    await tapClose(tester);
    expect(fakes.feedApi.listCalls.length, equals(1));

    await tapEdit(tester);
    expect(fakes.feedApi.listCalls, equals([FeedStatus.current, FeedStatus.current]));
  });

  testWidgets('編輯中監看到新資料：不覆蓋輸入內容；按 close 後還原成最新的資料', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());
    await tapEdit(tester);

    await tester.enterText(findField('品名 *'), '飼料X');
    await tester.pump();

    await emitFeed(tester, fakes, Feed(feedID: 1, foodName: '飼料A2', startDate: DateTime(2026, 10, 2)));

    expectEditMode();
    expect(fieldText(tester, '品名 *'), equals('飼料X'));
    expect(fieldText(tester, '開始日'), equals('2026/10/01'));

    await tapClose(tester);

    expectViewMode();
    expect(fieldText(tester, '品名'), equals('飼料A2'));
    expect(fieldText(tester, '開始日'), equals('2026/10/02'));
  });

  testWidgets('按 close：回到檢視模式，more_vert 重新出現，品名欄位失去焦點，不呼叫 update', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());
    await tapEdit(tester);

    await tester.enterText(findField('品名 *'), '飼料X');
    await tester.pump();
    final FocusNode focusNode = foodNameFocusNode(tester);

    expect(focusNode.hasFocus, isTrue);

    await tapClose(tester);

    expectViewMode();
    expect(fieldText(tester, '品名'), equals('飼料A'));
    expect(find.byTooltip('更多選項'), findsOneWidget);
    expect(focusNode.hasFocus, isFalse);
    expect(fakes.feedApi.updateCalls, isEmpty);
  });

  testWidgets('編輯中讀取失敗：顯示 LoadErrorView；按「重試」重新讀取全部，拿到資料後仍是編輯模式', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());
    await tapEdit(tester);

    await tester.enterText(findField('品名 *'), '飼料X');
    await tester.pump();

    await emitError(tester, fakes, CommonErrorCode.internal);

    expectLoadError();

    await tapRetry(tester);

    expect(fakes.feedApi.watchViewCalls, equals([1, 1]));
    expect(fakes.acceptanceApi.watchListCalls, equals([1, 1]));
    expect(fakes.catApi.watchListCalls, equals([null, null]));
    // 顆粒大小與接受度，各讀取兩次
    expect(fakes.careDimensionApi.listCalls.length, equals(4));
    expect(fakes.careDimensionApi.listOptionsCalls.length, equals(4));

    await emitFeed(tester, fakes, Feed(feedID: 1, foodName: '飼料A2', startDate: DateTime(2026, 10, 2)));
    await emitAcceptanceData(tester, fakes);

    expect(find.byType(LoadErrorView), findsNothing);
    expectEditMode();
    expect(fieldText(tester, '品名 *'), equals('飼料A2'));
    expect(find.byTooltip('更多選項'), findsNothing);
  });

  testWidgets('編輯模式按返回：回到上一頁，不呼叫 update', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());
    await tapEdit(tester);

    await tester.enterText(findField('品名 *'), '飼料X');
    await tester.pump();

    await tapBack(tester);

    expectBackToPreviousPage();
    expect(fakes.feedApi.updateCalls, isEmpty);
  });
}

void testEndCurrentFeeds() {
  testWidgets('有開始日不晚於這款的正在食用的飼料：填上開始日後出現勾選項，預設勾選', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final Fakes fakes = Fakes();
      fakes.feedApi.listResult = earlierCurrentFeeds();
      await pumpViewWithFeed(tester, fakes, stockFeed());
      await tapEdit(tester);

      expect(findEndCurrentFeeds(), findsNothing);

      await pickStartDay(tester, '15');

      expect(findEndCurrentFeeds(), findsOneWidget);
      expect(isEndCurrentFeedsChecked(tester), isTrue);
    });
  });

  testWidgets('正在食用的飼料讀取中：勾選項出現', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final Fakes fakes = Fakes();
      fakes.feedApi.listGate = Completer<void>();
      await pumpViewWithFeed(tester, fakes, stockFeed());
      await tapEdit(tester);

      await pickStartDay(tester, '15');

      expect(fakes.feedApi.listCalls.length, equals(1));
      expect(findEndCurrentFeeds(), findsOneWidget);
    });
  });

  testWidgets('正在食用的飼料讀取失敗：勾選項出現，不顯示 SnackBar', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final Fakes fakes = Fakes();
      fakes.feedApi.listError = const ApiException(CommonErrorCode.internal);
      await pumpViewWithFeed(tester, fakes, stockFeed());
      await tapEdit(tester);

      expect(fakes.feedApi.listCalls.length, equals(1));
      expect(find.byType(SnackBar), findsNothing);

      await pickStartDay(tester, '15');

      expect(findEndCurrentFeeds(), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  testWidgets('沒有正在食用的飼料：勾選項不出現', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final Fakes fakes = Fakes();
      await pumpViewWithFeed(tester, fakes, stockFeed());
      await tapEdit(tester);

      await pickStartDay(tester, '15');

      expect(fieldText(tester, '開始日'), equals('2026/10/15'));
      expect(findEndCurrentFeeds(), findsNothing);
    });
  });

  testWidgets('好幾次讀取同時進行：只採用最後發出的那一次，先發出的結果較晚回來也丟掉', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final Fakes fakes = Fakes();
      await pumpViewWithFeed(tester, fakes, stockFeed());

      // 第一次讀取停住
      final Completer<void> firstGate = Completer<void>();
      fakes.feedApi.listGate = firstGate;
      await tapEdit(tester);
      await tapClose(tester);

      // 第二次讀取也停住
      final Completer<void> secondGate = Completer<void>();
      fakes.feedApi.listGate = secondGate;
      await tapEdit(tester);

      expect(fakes.feedApi.listCalls.length, equals(2));

      // 兩次都還沒回應：讀取中，勾選項出現
      await pickStartDay(tester, '15');
      expect(findEndCurrentFeeds(), findsOneWidget);

      // 第二次回應：沒有正在食用的飼料，勾選項消失
      fakes.feedApi.listResult = [];
      secondGate.complete();
      await tester.pumpAndSettle();
      expect(findEndCurrentFeeds(), findsNothing);

      // 第一次較晚回應：結果丟掉，勾選項仍不出現
      fakes.feedApi.listResult = earlierCurrentFeeds();
      firstGate.complete();
      await tester.pumpAndSettle();
      expect(findEndCurrentFeeds(), findsNothing);
    });
  });

  testWidgets('新增模式：開啟畫面時讀取正在食用的飼料', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.create());

    expect(fakes.feedApi.listCalls, equals([FeedStatus.current]));
  });
}

void testEditSave() {
  testWidgets('所有欄位都有值：以 feedID 與所有欄位呼叫 update，品名、備註是原始文字', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, fullFeed());
    await tapEdit(tester);

    await tester.enterText(findField('品名 *'), '  飼料B2  ');
    await tester.enterText(findField('備註'), '  備註B2  ');
    await tapSave(tester);

    expect(
      fakes.feedApi.updateCalls,
      equals([(
        feedID: 1,
        foodName: '  飼料B2  ',
        startDate: DateTime(2026, 9, 1), clearStartDate: false,
        endDate: DateTime(2026, 10, 1), clearEndDate: false,
        feedGranuleOptText: '中', clearFeedGranuleOptText: false,
        note: '  備註B2  ', clearNote: false
      )])
    );
    expect(fakes.feedApi.endCurrentFeedsCalls, isEmpty);
  });

  testWidgets('欄位沒有值：開始日、結束日、顆粒大小送 clearXxx: true，備註送空字串', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, stockFeed());
    await tapEdit(tester);

    await tapSave(tester);

    expect(
      fakes.feedApi.updateCalls,
      equals([(
        feedID: 1,
        foodName: '飼料C',
        startDate: null, clearStartDate: true,
        endDate: null, clearEndDate: true,
        feedGranuleOptText: null, clearFeedGranuleOptText: true,
        note: '', clearNote: false
      )])
    );
  });

  testWidgets('品名只輸入空白：顯示「請輸入品名」，品名欄位取得焦點，不呼叫 api，留在編輯模式', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final Fakes fakes = Fakes();
      fakes.feedApi.listResult = earlierCurrentFeeds();
      await pumpViewWithFeed(tester, fakes, stockFeed());
      await tapEdit(tester);

      // 勾選項出現、而且有勾選，確認連 endCurrentFeeds 也不呼叫
      await pickStartDay(tester, '15');
      expect(isEndCurrentFeedsChecked(tester), isTrue);

      await tester.enterText(findField('品名 *'), '   ');
      await clearFocus(tester);

      expect(foodNameFocusNode(tester).hasFocus, isFalse);

      await tapSave(tester);

      expect(find.widgetWithText(SnackBar, '請輸入品名'), findsOneWidget);
      expect(foodNameFocusNode(tester).hasFocus, isTrue);
      expect(fakes.feedApi.endCurrentFeedsCalls, isEmpty);
      expect(fakes.feedApi.updateCalls, isEmpty);
      expectEditMode();
    });
  });

  testWidgets('有勾選：先以開始日呼叫 endCurrentFeeds，成功後才呼叫 update', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final Fakes fakes = Fakes();
      final Completer<void> gate = Completer<void>();
      fakes.feedApi.listResult = earlierCurrentFeeds();
      fakes.feedApi.endCurrentFeedsGate = gate;
      await pumpViewWithFeed(tester, fakes, stockFeed());
      await tapEdit(tester);
      await pickStartDay(tester, '15');

      await tapSave(tester);

      // endCurrentFeeds 還沒回應
      expect(fakes.feedApi.endCurrentFeedsCalls, equals([DateTime(2026, 10, 15)]));
      expect(fakes.feedApi.updateCalls, isEmpty);

      gate.complete();
      await tester.pumpAndSettle();

      expect(fakes.feedApi.updateCalls.length, equals(1));
      expect(fakes.feedApi.updateCalls.single.startDate, equals(DateTime(2026, 10, 15)));
      expectViewMode();
    });
  });

  testWidgets('取消勾選後儲存：不呼叫 endCurrentFeeds', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final Fakes fakes = Fakes();
      fakes.feedApi.listResult = earlierCurrentFeeds();
      await pumpViewWithFeed(tester, fakes, stockFeed());
      await tapEdit(tester);
      await pickStartDay(tester, '15');

      await tapAndSettle(tester, findEndCurrentFeeds());
      expect(isEndCurrentFeedsChecked(tester), isFalse);

      await tapSave(tester);

      expect(fakes.feedApi.endCurrentFeedsCalls, isEmpty);
      expect(fakes.feedApi.updateCalls.length, equals(1));
    });
  });

  testWidgets('勾選項沒有出現：不呼叫 endCurrentFeeds', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final Fakes fakes = Fakes();
      await pumpViewWithFeed(tester, fakes, stockFeed());
      await tapEdit(tester);
      await pickStartDay(tester, '15');

      expect(findEndCurrentFeeds(), findsNothing);

      await tapSave(tester);

      expect(fakes.feedApi.endCurrentFeedsCalls, isEmpty);
      expect(fakes.feedApi.updateCalls.length, equals(1));
    });
  });

  testWidgets('endCurrentFeeds 失敗：顯示「儲存失敗，請重試」，不呼叫 update，保留輸入內容，留在編輯模式', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final Fakes fakes = Fakes();
      fakes.feedApi.listResult = earlierCurrentFeeds();
      fakes.feedApi.endCurrentFeedsError = const ApiException(CommonErrorCode.internal);
      await pumpViewWithFeed(tester, fakes, stockFeed());
      await tapEdit(tester);

      await tester.enterText(findField('品名 *'), '飼料C2');
      await pickStartDay(tester, '15');
      await tapSave(tester);

      expect(fakes.feedApi.endCurrentFeedsCalls.length, equals(1));
      expect(fakes.feedApi.updateCalls, isEmpty);
      expect(find.widgetWithText(SnackBar, '儲存失敗，請重試'), findsOneWidget);
      expectEditMode();
      expect(fieldText(tester, '品名 *'), equals('飼料C2'));
      expect(fieldText(tester, '開始日'), equals('2026/10/15'));
      expect(isEndCurrentFeedsChecked(tester), isTrue);
    });
  });

  testWidgets('endCurrentFeeds 成功、update 失敗：顯示「儲存失敗，請重試」；重試時再呼叫一次兩者', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final Fakes fakes = Fakes();
      fakes.feedApi.listResult = earlierCurrentFeeds();
      fakes.feedApi.updateError = const ApiException(CommonErrorCode.internal);
      await pumpViewWithFeed(tester, fakes, stockFeed());
      await tapEdit(tester);
      await pickStartDay(tester, '15');

      await tapSave(tester);

      expect(fakes.feedApi.endCurrentFeedsCalls.length, equals(1));
      expect(fakes.feedApi.updateCalls.length, equals(1));
      expect(find.widgetWithText(SnackBar, '儲存失敗，請重試'), findsOneWidget);
      expectEditMode();

      fakes.feedApi.updateError = null;
      await tapSave(tester);

      expect(fakes.feedApi.endCurrentFeedsCalls, equals([DateTime(2026, 10, 15), DateTime(2026, 10, 15)]));
      expect(fakes.feedApi.updateCalls.length, equals(2));
      expectViewMode();
    });
  });

  testWidgets('儲存中：結束其他飼料與儲存這款的期間，check、close 都不能按，再點也不會重複呼叫；失敗回應後恢復', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final Fakes fakes = Fakes();
      final Completer<void> endGate = Completer<void>();
      final Completer<void> updateGate = Completer<void>();
      fakes.feedApi.listResult = earlierCurrentFeeds();
      fakes.feedApi.endCurrentFeedsGate = endGate;
      fakes.feedApi.updateGate = updateGate;
      await pumpViewWithFeed(tester, fakes, stockFeed());
      await tapEdit(tester);
      await pickStartDay(tester, '15');

      expect(isCardButtonEnabled(tester, Icons.check), isTrue);
      expect(isCardButtonEnabled(tester, Icons.close), isTrue);

      await tapSave(tester);

      // endCurrentFeeds 還沒回應
      expect(isCardButtonEnabled(tester, Icons.check), isFalse);
      expect(isCardButtonEnabled(tester, Icons.close), isFalse);

      await tapSave(tester);
      await tapClose(tester);

      expect(fakes.feedApi.endCurrentFeedsCalls.length, equals(1));
      expectEditMode();

      // update 還沒回應
      endGate.complete();
      await tester.pumpAndSettle();

      expect(fakes.feedApi.updateCalls.length, equals(1));
      expect(isCardButtonEnabled(tester, Icons.check), isFalse);
      expect(isCardButtonEnabled(tester, Icons.close), isFalse);

      await tapSave(tester);
      await tapClose(tester);

      expect(fakes.feedApi.endCurrentFeedsCalls.length, equals(1));
      expect(fakes.feedApi.updateCalls.length, equals(1));
      expectEditMode();

      fakes.feedApi.updateError = const ApiException(CommonErrorCode.internal);
      updateGate.complete();
      await tester.pumpAndSettle();

      expect(isCardButtonEnabled(tester, Icons.check), isTrue);
      expect(isCardButtonEnabled(tester, Icons.close), isTrue);
    });
  });

  testWidgets('update 失敗（internal）：顯示「儲存失敗，請重試」，保留輸入內容，留在編輯模式', (tester) async {
    final Fakes fakes = Fakes();
    fakes.feedApi.updateError = const ApiException(CommonErrorCode.internal);
    await pumpViewWithFeed(tester, fakes, fullFeed());
    await tapEdit(tester);

    await tester.enterText(findField('品名 *'), '飼料B2');
    await tapAndSettle(tester, findChip('大'));
    await tapSave(tester);

    expect(fakes.feedApi.updateCalls.length, equals(1));
    expect(find.widgetWithText(SnackBar, '儲存失敗，請重試'), findsOneWidget);
    expectEditMode();
    expect(fieldText(tester, '品名 *'), equals('飼料B2'));
    expect(tester.widget<ChoiceChip>(findChip('大')).selected, isTrue);
    expectOnDetailScreen();
  });

  testWidgets('儲存成功：回到檢視模式，more_vert 重新出現，品名欄位失去焦點，不顯示提示', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());
    await tapEdit(tester);

    await tester.enterText(findField('品名 *'), '飼料A2');
    await tester.pump();
    final FocusNode focusNode = foodNameFocusNode(tester);

    expect(focusNode.hasFocus, isTrue);

    await tapSave(tester);

    expectViewMode();
    expect(find.byTooltip('更多選項'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(focusNode.hasFocus, isFalse);
  });

  testWidgets('儲存成功，先切回檢視、新資料才到：每一步都顯示存入的值', (tester) async {
    final Fakes fakes = Fakes();
    final Completer<void> gate = Completer<void>();
    fakes.feedApi.updateGate = gate;
    await pumpViewWithFeed(tester, fakes, currentFeed());
    await tapEdit(tester);

    await tester.enterText(findField('品名 *'), '  飼料A2  ');
    await tapSave(tester);

    // update 還沒回應
    expect(fakes.feedApi.updateCalls.length, equals(1));
    expectEditMode();

    // 切回檢視；監看到的資料仍是飼料A
    gate.complete();
    await tester.pumpAndSettle();

    expectViewMode();
    expect(fieldText(tester, '品名'), equals('飼料A2'));

    // 新資料才到
    await emitFeed(tester, fakes, Feed(feedID: 1, foodName: '飼料A2', startDate: DateTime(2026, 10, 1)));

    expectViewMode();
    expect(fieldText(tester, '品名'), equals('飼料A2'));
  });

  testWidgets('儲存中按返回離開這一頁，之後 update 才回應：不發生錯誤', (tester) async {
    final Fakes fakes = Fakes();
    final Completer<void> gate = Completer<void>();
    fakes.feedApi.updateGate = gate;
    await pumpViewWithFeed(tester, fakes, currentFeed());
    await tapEdit(tester);

    await tapSave(tester);
    expect(fakes.feedApi.updateCalls.length, equals(1));

    await tapBack(tester);
    expectBackToPreviousPage();

    gate.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expectBackToPreviousPage();
  });

  testWidgets('儲存中按返回離開這一頁，之後 update 才回應失敗：不發生錯誤，不顯示提示', (tester) async {
    final Fakes fakes = Fakes();
    final Completer<void> gate = Completer<void>();
    fakes.feedApi.updateGate = gate;
    await pumpViewWithFeed(tester, fakes, currentFeed());
    await tapEdit(tester);

    await tapSave(tester);
    expect(fakes.feedApi.updateCalls.length, equals(1));

    await tapBack(tester);
    expectBackToPreviousPage();

    fakes.feedApi.updateError = const ApiException(CommonErrorCode.internal);
    gate.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(SnackBar), findsNothing);
    expectBackToPreviousPage();
  });
}

void testCreate() {
  testWidgets('create()：標題「新增飼料」，欄位是空的，只有 check，不顯示 more_vert，不呼叫 watchView，不監看接受度與貓，只讀取顆粒大小的選項', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.create());

    expectCreateMode();
    expect(fieldText(tester, '品名 *'), isEmpty);
    expect(fieldText(tester, '開始日'), isEmpty);
    expect(fieldText(tester, '結束日'), isEmpty);
    expect(fieldText(tester, '備註'), isEmpty);
    expect(findChip('大'), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsNothing);
    expect(fakes.feedApi.watchViewCalls, isEmpty);
    expect(fakes.acceptanceApi.watchListCalls, isEmpty);
    expect(fakes.catApi.watchListCalls, isEmpty);
    expect(fakes.careDimensionApi.listOptionsCalls, equals([2]));
  });

  testWidgets('新增模式按返回：回到上一頁，不呼叫 create', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.create());

    await tester.enterText(findField('品名 *'), '飼料D');
    await tester.pump();

    await tapBack(tester);

    expectBackToPreviousPage();
    expect(fakes.feedApi.createCalls, isEmpty);
  });

  testWidgets('品名沒填就按 check：顯示「請輸入品名」，品名欄位取得焦點，不呼叫 create', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.create());

    expect(foodNameFocusNode(tester).hasFocus, isFalse);

    await tapSave(tester);

    expect(find.widgetWithText(SnackBar, '請輸入品名'), findsOneWidget);
    expect(foodNameFocusNode(tester).hasFocus, isTrue);
    expect(fakes.feedApi.createCalls, isEmpty);
    expectCreateMode();
  });

  testWidgets('按 check：以品名的原始文字、選好的日期與顆粒大小、備註的原始文字呼叫 create', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final Fakes fakes = Fakes();
      await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.create());

      await tester.enterText(findField('品名 *'), '  飼料D  ');
      await pickStartDay(tester, '15');
      await tapAndSettle(tester, findChip('小'));
      await tester.enterText(findField('備註'), '  備註D  ');
      await tapSave(tester);

      expect(
        fakes.feedApi.createCalls,
        equals([(
          foodName: '  飼料D  ',
          startDate: DateTime(2026, 10, 15),
          endDate: null,
          feedGranuleOptText: '小',
          note: '  備註D  '
        )])
      );
      expect(fakes.feedApi.endCurrentFeedsCalls, isEmpty);
    });
  });

  testWidgets('有勾選：先以開始日呼叫 endCurrentFeeds，成功後才呼叫 create', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final Fakes fakes = Fakes();
      final Completer<void> gate = Completer<void>();
      fakes.feedApi.listResult = earlierCurrentFeeds();
      fakes.feedApi.endCurrentFeedsGate = gate;
      await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.create());

      await tester.enterText(findField('品名 *'), '飼料D');
      await pickStartDay(tester, '15');

      expect(isEndCurrentFeedsChecked(tester), isTrue);

      await tapSave(tester);

      // endCurrentFeeds 還沒回應
      expect(fakes.feedApi.endCurrentFeedsCalls, equals([DateTime(2026, 10, 15)]));
      expect(fakes.feedApi.createCalls, isEmpty);

      gate.complete();
      await tester.pumpAndSettle();

      expect(fakes.feedApi.createCalls.length, equals(1));
    });
  });

  testWidgets('儲存中：check 不能按，再點也不會重複呼叫 create；失敗回應後恢復', (tester) async {
    final Fakes fakes = Fakes();
    final Completer<void> gate = Completer<void>();
    fakes.feedApi.createGate = gate;
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.create());

    expect(isCardButtonEnabled(tester, Icons.check), isTrue);

    await tester.enterText(findField('品名 *'), '飼料D');
    await tapSave(tester);

    expect(isCardButtonEnabled(tester, Icons.check), isFalse);

    await tapSave(tester);

    expect(fakes.feedApi.createCalls.length, equals(1));
    expectCreateMode();

    fakes.feedApi.createError = const ApiException(CommonErrorCode.internal);
    gate.complete();
    await tester.pumpAndSettle();

    expect(isCardButtonEnabled(tester, Icons.check), isTrue);
  });

  testWidgets('create 失敗（internal）：顯示「儲存失敗，請重試」，保留輸入內容，留在新增模式', (tester) async {
    final Fakes fakes = Fakes();
    fakes.feedApi.createError = const ApiException(CommonErrorCode.internal);
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.create());

    await tester.enterText(findField('品名 *'), '飼料D');
    await tapSave(tester);

    expect(fakes.feedApi.createCalls.length, equals(1));
    expect(find.widgetWithText(SnackBar, '儲存失敗，請重試'), findsOneWidget);
    expectCreateMode();
    expect(fieldText(tester, '品名 *'), equals('飼料D'));
    expect(fakes.feedApi.watchViewCalls, isEmpty);
    expectOnDetailScreen();
  });

  testWidgets('新增成功：標題變成「詳細資訊」，監看新的 feedID；資料送到後顯示檢視模式與 more_vert', (tester) async {
    final Fakes fakes = Fakes();
    fakes.feedApi.createResult = 5;
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.create());

    await tester.enterText(findField('品名 *'), '飼料D');
    await tester.pump();
    final FocusNode focusNode = foodNameFocusNode(tester);

    expect(focusNode.hasFocus, isTrue);

    await tapSave(tester);

    // 資料到之前：讀取中，內容區留白
    expectTitle('詳細資訊');
    expect(fakes.feedApi.watchViewCalls, equals([5]));
    // 換成新飼料的 feedID 之後，開始監看接受度與貓
    expect(fakes.acceptanceApi.watchListCalls, equals([5]));
    expect(fakes.catApi.watchListCalls, equals([null]));
    expectLoadingContent();
    expect(find.byType(SnackBar), findsNothing);
    expect(focusNode.hasFocus, isFalse);

    await emitFeed(tester, fakes, Feed(feedID: 5, foodName: '飼料D'));
    await emitAcceptanceData(tester, fakes);

    expectViewMode();
    expect(fieldText(tester, '品名'), equals('飼料D'));
    expect(fieldText(tester, '開始日'), equals('—'));
    expect(find.byTooltip('更多選項'), findsOneWidget);
    expectOnDetailScreen();
  });
}

void testLoadError() {
  testWidgets('watchView 失敗：顯示 LoadErrorView，不顯示 more_vert', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.view(feedID: 1));
    await emitError(tester, fakes, CommonErrorCode.internal);

    expectLoadError();
  });

  testWidgets('CareDimensionApi.list() 失敗，飼料還沒到：讀取失敗優先，顯示 LoadErrorView', (tester) async {
    final Fakes fakes = Fakes();
    fakes.careDimensionApi.listError = const ApiException(CommonErrorCode.internal);
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.view(feedID: 1));

    expect(fakes.careDimensionApi.listOptionsCalls, isEmpty);
    expectLoadError();
  });

  testWidgets('listOptions() 失敗：顯示 LoadErrorView', (tester) async {
    final Fakes fakes = Fakes();
    fakes.careDimensionApi.listOptionsError = const ApiException(CommonErrorCode.internal);
    await pumpViewWithFeed(tester, fakes, currentFeed());

    expectLoadError();
  });

  testWidgets('找不到顆粒大小的面向：顯示 LoadErrorView', (tester) async {
    final Fakes fakes = Fakes();
    fakes.careDimensionApi.listResultsByCode[CareDimensionCode.feedGranuleSize] = [];
    await pumpViewWithFeed(tester, fakes, currentFeed());

    // 只有接受度的選項
    expect(fakes.careDimensionApi.listOptionsCalls, equals([1]));
    expectLoadError();
  });

  testWidgets('找不到接受度的面向：顯示 LoadErrorView', (tester) async {
    final Fakes fakes = Fakes();
    fakes.careDimensionApi.listResultsByCode[CareDimensionCode.feedAcceptance] = [];
    await pumpViewWithFeed(tester, fakes, currentFeed());

    // 只有顆粒大小的選項
    expect(fakes.careDimensionApi.listOptionsCalls, equals([2]));
    expectLoadError();
  });

  testWidgets('讀取失敗後不自動重試；按「重試」重新讀取全部，拿到資料後顯示內容', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.view(feedID: 1));
    await emitError(tester, fakes, CommonErrorCode.internal);

    expectLoadError();
    expect(fakes.feedApi.watchViewCalls.length, equals(1));

    await tester.pump(const Duration(seconds: 1));
    expect(fakes.feedApi.watchViewCalls.length, equals(1));
    expect(fakes.acceptanceApi.watchListCalls.length, equals(1));
    expect(fakes.catApi.watchListCalls.length, equals(1));
    expect(fakes.careDimensionApi.listCalls.length, equals(2));

    await tapRetry(tester);

    expect(fakes.feedApi.watchViewCalls, equals([1, 1]));
    expect(fakes.acceptanceApi.watchListCalls, equals([1, 1]));
    expect(fakes.catApi.watchListCalls, equals([null, null]));
    // 顆粒大小與接受度，各讀取兩次
    expect(fakes.careDimensionApi.listCalls.length, equals(4));
    expect(fakes.careDimensionApi.listOptionsCalls.length, equals(4));

    await emitFeed(tester, fakes, currentFeed());
    await emitAcceptanceData(tester, fakes);

    expect(find.byType(LoadErrorView), findsNothing);
    expect(find.byType(FeedBasicInfoCard), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsOneWidget);
  });

  testWidgets('invalidID 而有上一筆資料：繼續顯示上一筆，照常顯示 more_vert', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());
    expect(find.byType(FeedBasicInfoCard), findsOneWidget);

    await emitError(tester, fakes, FeedErrorCode.invalidID);

    expect(find.byType(LoadErrorView), findsNothing);
    expect(find.byType(FeedBasicInfoCard), findsOneWidget);
    expect(fieldText(tester, '品名'), equals('飼料A'));
    expect(find.byTooltip('更多選項'), findsOneWidget);
  });

  testWidgets('invalidID 而沒有上一筆資料：顯示 LoadErrorView', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.view(feedID: 1));
    await emitError(tester, fakes, FeedErrorCode.invalidID);

    expectLoadError();
  });

  testWidgets('接受度的監看送出 invalidFeedID 而有上一筆資料：繼續顯示上一筆，照常顯示 more_vert', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());

    await emitAcceptanceError(tester, fakes, FeedAcceptanceErrorCode.invalidFeedID);

    expect(find.byType(LoadErrorView), findsNothing);
    expect(find.byType(FeedBasicInfoCard), findsOneWidget);
    expect(find.byTooltip('更多選項'), findsOneWidget);
  });

  testWidgets('接受度的監看送出 invalidFeedID 而沒有上一筆資料：顯示 LoadErrorView', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.view(feedID: 1));
    await emitFeed(tester, fakes, currentFeed());

    await emitAcceptanceError(tester, fakes, FeedAcceptanceErrorCode.invalidFeedID);

    expectLoadError();
  });

  testWidgets('接受度的監看送出 invalidFeedID 以外的錯誤，即使有上一筆資料也顯示 LoadErrorView', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());

    await emitAcceptanceError(tester, fakes, CommonErrorCode.internal);

    expectLoadError();
  });

  testWidgets('貓的監看失敗：顯示 LoadErrorView', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());

    fakes.catApi.listControllers.last.addError(const ApiException(CommonErrorCode.internal));
    await tester.pumpAndSettle();

    expectLoadError();
  });

  testWidgets('invalidID 以外的錯誤，即使有上一筆資料也顯示 LoadErrorView', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());
    expect(find.byType(FeedBasicInfoCard), findsOneWidget);

    await emitError(tester, fakes, CommonErrorCode.internal);

    expectLoadError();
  });

  testWidgets('新增模式選項讀取失敗：顯示 LoadErrorView；按「重試」不呼叫 watchView，讀到後顯示新增模式', (tester) async {
    final Fakes fakes = Fakes();
    fakes.careDimensionApi.listError = const ApiException(CommonErrorCode.internal);
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.create());

    expectLoadError();
    expectTitle('新增飼料');

    fakes.careDimensionApi.listError = null;
    await tapRetry(tester);

    expect(fakes.careDimensionApi.listCalls.length, equals(2));
    expect(fakes.feedApi.watchViewCalls, isEmpty);
    expect(find.byType(LoadErrorView), findsNothing);
    expectCreateMode();
  });
}

void testDelete() {
  testWidgets('確認對話框的標題、內文與按鈕', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());

    await selectMenuItem(tester, '刪除');

    expect(find.descendant(of: find.byType(AlertDialog), matching: find.text('刪除飼料A')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('會一併刪除各貓的接受度與備註，刪除後無法復原。')
      ),
      findsOneWidget
    );
    expect(findAlertDialogButton('取消'), findsOneWidget);
    expect(findAlertDialogButton('刪除'), findsOneWidget);
    expect(fakes.feedApi.deleteCalls, isEmpty);
  });

  testWidgets('按「取消」：關閉對話框，不呼叫 delete，留在這一頁', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());

    await selectMenuItem(tester, '刪除');
    expect(find.byType(AlertDialog), findsOneWidget);

    await tapAndSettle(tester, findAlertDialogButton('取消'));

    expect(find.byType(AlertDialog), findsNothing);
    expect(fakes.feedApi.deleteCalls, isEmpty);
    expectOnDetailScreen();
  });

  testWidgets('刪除成功：以 feedID 呼叫 delete，回到上一頁', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());

    await selectMenuItem(tester, '刪除');
    expect(find.byType(AlertDialog), findsOneWidget);

    await tapAndSettle(tester, findAlertDialogButton('刪除'));

    expect(fakes.feedApi.deleteCalls, equals([1]));
    expectBackToPreviousPage();
  });

  testWidgets('刪除收到 invalidID：當作成功，回到上一頁，不顯示提示', (tester) async {
    final Fakes fakes = Fakes();
    fakes.feedApi.deleteError = const ApiException(FeedErrorCode.invalidID);
    await pumpViewWithFeed(tester, fakes, currentFeed());

    await selectMenuItem(tester, '刪除');
    await tapAndSettle(tester, findAlertDialogButton('刪除'));

    expect(fakes.feedApi.deleteCalls, equals([1]));
    expect(find.byType(SnackBar), findsNothing);
    expectBackToPreviousPage();
  });

  testWidgets('刪除失敗（internal）：顯示「刪除失敗，請重試」，留在這一頁', (tester) async {
    final Fakes fakes = Fakes();
    fakes.feedApi.deleteError = const ApiException(CommonErrorCode.internal);
    await pumpViewWithFeed(tester, fakes, currentFeed());

    await selectMenuItem(tester, '刪除');
    await tapAndSettle(tester, findAlertDialogButton('刪除'));

    expect(fakes.feedApi.deleteCalls, equals([1]));
    expect(find.widgetWithText(SnackBar, '刪除失敗，請重試'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expectOnDetailScreen();
  });
}

void testAcceptanceCard() {
  testWidgets('正在食用：顯示接受度卡片，列出未封存的貓與有紀錄的已封存的貓，晶片是選項，選取的是資料庫裡的值', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithAcceptances(tester, fakes);

    expect(findAcceptanceCard(), findsOneWidget);
    expect(find.descendant(of: findAcceptanceCard(), matching: find.byType(OptionChipGroup)), findsNWidgets(3));
    // 未封存的在前，已封存的在後；阿白沒有紀錄，不列出
    final double huaTop = tester.getTopLeft(find.descendant(of: findAcceptanceCard(), matching: find.textContaining('小花'))).dy;
    final double heiTop = tester.getTopLeft(find.descendant(of: findAcceptanceCard(), matching: find.textContaining('小黑'))).dy;
    final double juTop = tester.getTopLeft(find.descendant(of: findAcceptanceCard(), matching: find.textContaining('阿橘'))).dy;
    expect(huaTop, lessThan(heiTop));
    expect(heiTop, lessThan(juTop));
    expect(find.descendant(of: findAcceptanceCard(), matching: find.textContaining('阿白')), findsNothing);
    // 接受度的選項，依 sortOrder
    expect(acceptanceChipTexts(tester, 0), equals(['超級不愛', '不愛', '普通', '喜歡']));
    expect(acceptanceChipTexts(tester, 0, selectedOnly: true), equals(['喜歡']));
    expect(acceptanceChipTexts(tester, 1, selectedOnly: true), isEmpty);
    expect(acceptanceChipTexts(tester, 2, selectedOnly: true), equals(['普通']));
    expect(find.descendant(of: findAcceptanceCard(), matching: find.text('備註花')), findsOneWidget);
  });

  testWidgets('監看到新的接受度：晶片跟著更新', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithAcceptances(tester, fakes);

    expect(acceptanceChipTexts(tester, 1, selectedOnly: true), isEmpty);

    fakes.acceptanceApi.listControllers.last.add([
      ...acceptanceRecords(),
      FeedAcceptance(feedAcptID: 3, feedID: 1, catID: 2, acceptanceOptText: '不愛')
    ]);
    await tester.pumpAndSettle();

    expect(acceptanceChipTexts(tester, 1, selectedOnly: true), equals(['不愛']));
  });

  testWidgets('沒有貓：接受度卡片顯示「目前沒有可以評分的貓」', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());

    expect(find.descendant(of: findAcceptanceCard(), matching: find.text('目前沒有可以評分的貓')), findsOneWidget);
  });

  testWidgets('囤糧：沒有接受度卡片；編輯時填上開始日、還沒儲存也沒有；儲存後監看到有開始日的資料才出現', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final Fakes fakes = Fakes();
      await pumpFeedDetailScreen(tester, fakes, screen: FeedDetailScreen.view(feedID: stockFeed().feedID));
      await emitFeed(tester, fakes, stockFeed());
      await emitAcceptanceData(tester, fakes, acceptances: acceptanceRecords(), cats: acceptanceCats());

      expect(find.byType(FeedBasicInfoCard), findsOneWidget);
      expect(findAcceptanceCard(), findsNothing);

      await tapEdit(tester);
      await pickStartDay(tester, '15');

      expect(fieldText(tester, '開始日'), equals('2026/10/15'));
      expect(findAcceptanceCard(), findsNothing);

      await tapSave(tester);

      // 已切回檢視，監看到的資料仍是囤糧
      expectViewMode();
      expect(findAcceptanceCard(), findsNothing);

      await emitFeed(tester, fakes, Feed(feedID: 1, foodName: '飼料C', startDate: DateTime(2026, 10, 15)));

      expect(findAcceptanceCard(), findsOneWidget);
    });
  });

  testWidgets('新增模式：沒有接受度卡片', (tester) async {
    final Fakes fakes = Fakes();
    await pumpFeedDetailScreen(tester, fakes, screen: const FeedDetailScreen.create());

    expectCreateMode();
    expect(findAcceptanceCard(), findsNothing);
  });

  testWidgets('編輯模式：接受度卡片仍顯示但停用，點晶片、點備註列都沒有反應；回到檢視後恢復', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithAcceptances(tester, fakes);
    await tapEdit(tester);

    expect(findAcceptanceCard(), findsOneWidget);

    await tapInAcceptanceCard(tester, findAcceptanceChip(1, '普通'));
    await tapInAcceptanceCard(tester, findAcceptanceNoteRow(0));

    expect(fakes.acceptanceApi.setAcceptanceCalls, isEmpty);
    expect(find.byType(AcceptanceNoteDialog), findsNothing);

    // 點接受度卡片時列表已往下捲，close 所在的飼料資料卡片第一列捲出畫面、沒有建立，先捲回最上面
    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    await tapClose(tester);
    await tapInAcceptanceCard(tester, findAcceptanceChip(1, '普通'));

    expect(fakes.acceptanceApi.setAcceptanceCalls, equals([(feedID: 1, catID: 2, acceptanceOptText: '普通')]));
  });
}

void testAcceptanceRating() {
  testWidgets('點未選取的晶片：以 feedID、catID 與晶片的文字呼叫 setAcceptance，不顯示提示；監看送出新資料前，晶片仍是原本的選擇', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithAcceptances(tester, fakes);

    await tapInAcceptanceCard(tester, findAcceptanceChip(1, '普通'));

    expect(fakes.acceptanceApi.setAcceptanceCalls, equals([(feedID: 1, catID: 2, acceptanceOptText: '普通')]));
    expect(fakes.acceptanceApi.clearAcceptanceCalls, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
    // 晶片只顯示資料庫裡的值
    expect(acceptanceChipTexts(tester, 1, selectedOnly: true), isEmpty);

    fakes.acceptanceApi.listControllers.last.add([
      ...acceptanceRecords(),
      FeedAcceptance(feedAcptID: 3, feedID: 1, catID: 2, acceptanceOptText: '普通')
    ]);
    await tester.pumpAndSettle();

    expect(acceptanceChipTexts(tester, 1, selectedOnly: true), equals(['普通']));
  });

  testWidgets('點已選取的晶片：以 feedID、catID 呼叫 clearAcceptance', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithAcceptances(tester, fakes);

    await tapInAcceptanceCard(tester, findAcceptanceChip(0, '喜歡'));

    expect(fakes.acceptanceApi.clearAcceptanceCalls, equals([(feedID: 1, catID: 1)]));
    expect(fakes.acceptanceApi.setAcceptanceCalls, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('setAcceptance 失敗：顯示「儲存失敗，請重試」，晶片維持原本的選擇', (tester) async {
    final Fakes fakes = Fakes();
    fakes.acceptanceApi.setAcceptanceError = const ApiException(CommonErrorCode.internal);
    await pumpViewWithAcceptances(tester, fakes);

    await tapInAcceptanceCard(tester, findAcceptanceChip(0, '普通'));

    expect(fakes.acceptanceApi.setAcceptanceCalls.length, equals(1));
    expect(find.widgetWithText(SnackBar, '儲存失敗，請重試'), findsOneWidget);
    expect(acceptanceChipTexts(tester, 0, selectedOnly: true), equals(['喜歡']));
  });

  testWidgets('儲存完成前：同一隻貓的晶片再點被忽略，另一隻貓可以點；完成後同一隻貓可以再點', (tester) async {
    final Fakes fakes = Fakes();
    final Completer<void> gate = Completer<void>();
    fakes.acceptanceApi.setAcceptanceGate = gate;
    await pumpViewWithAcceptances(tester, fakes);

    await tapInAcceptanceCard(tester, findAcceptanceChip(1, '普通'));
    expect(fakes.acceptanceApi.setAcceptanceCalls.length, equals(1));

    // 同一隻貓：忽略，連清除也不送
    await tapInAcceptanceCard(tester, findAcceptanceChip(1, '喜歡'));
    expect(fakes.acceptanceApi.setAcceptanceCalls.length, equals(1));

    // 另一隻貓：照常呼叫
    await tapInAcceptanceCard(tester, findAcceptanceChip(2, '喜歡'));
    expect(
      fakes.acceptanceApi.setAcceptanceCalls,
      equals([
        (feedID: 1, catID: 2, acceptanceOptText: '普通'),
        (feedID: 1, catID: 3, acceptanceOptText: '喜歡')
      ])
    );

    gate.complete();
    await tester.pumpAndSettle();

    await tapInAcceptanceCard(tester, findAcceptanceChip(1, '喜歡'));
    expect(fakes.acceptanceApi.setAcceptanceCalls.length, equals(3));
    expect(fakes.acceptanceApi.setAcceptanceCalls.last, equals((feedID: 1, catID: 2, acceptanceOptText: '喜歡')));
  });

  testWidgets('clearAcceptance 失敗：回應前再點被忽略；失敗後顯示「儲存失敗，請重試」，可以再點', (tester) async {
    final Fakes fakes = Fakes();
    final Completer<void> gate = Completer<void>();
    fakes.acceptanceApi.clearAcceptanceGate = gate;
    fakes.acceptanceApi.clearAcceptanceError = const ApiException(CommonErrorCode.internal);
    await pumpViewWithAcceptances(tester, fakes);

    await tapInAcceptanceCard(tester, findAcceptanceChip(0, '喜歡'));
    await tapInAcceptanceCard(tester, findAcceptanceChip(0, '喜歡'));

    expect(fakes.acceptanceApi.clearAcceptanceCalls.length, equals(1));
    expect(find.byType(SnackBar), findsNothing);

    gate.complete();
    await tester.pumpAndSettle();

    expect(find.widgetWithText(SnackBar, '儲存失敗，請重試'), findsOneWidget);
    expect(acceptanceChipTexts(tester, 0, selectedOnly: true), equals(['喜歡']));

    await tapInAcceptanceCard(tester, findAcceptanceChip(0, '喜歡'));
    expect(fakes.acceptanceApi.clearAcceptanceCalls.length, equals(2));
  });

  testWidgets('儲存中按返回離開這一頁，之後 setAcceptance 才回應失敗：不發生錯誤，不顯示提示', (tester) async {
    final Fakes fakes = Fakes();
    final Completer<void> gate = Completer<void>();
    fakes.acceptanceApi.setAcceptanceGate = gate;
    await pumpViewWithAcceptances(tester, fakes);

    await tapInAcceptanceCard(tester, findAcceptanceChip(1, '普通'));
    expect(fakes.acceptanceApi.setAcceptanceCalls.length, equals(1));

    await tapBack(tester);
    expectBackToPreviousPage();

    fakes.acceptanceApi.setAcceptanceError = const ApiException(CommonErrorCode.internal);
    gate.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(SnackBar), findsNothing);
    expectBackToPreviousPage();
  });
}

void testAcceptanceNote() {
  testWidgets('點備註列、按「確定」：以 feedID、catID 與原始文字呼叫 setNote，不顯示提示', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithAcceptances(tester, fakes);

    await tapInAcceptanceCard(tester, findAcceptanceNoteRow(0));

    expect(find.byType(AcceptanceNoteDialog), findsOneWidget);

    await tester.enterText(find.descendant(of: find.byType(AcceptanceNoteDialog), matching: find.byType(TextField)), '  新備註  ');
    await tapAndSettle(tester, findNoteDialogButton('確定'));

    expect(find.byType(AcceptanceNoteDialog), findsNothing);
    expect(fakes.acceptanceApi.setNoteCalls, equals([(feedID: 1, catID: 1, note: '  新備註  ')]));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('按「取消」：不呼叫 setNote', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithAcceptances(tester, fakes);

    await tapInAcceptanceCard(tester, findAcceptanceNoteRow(0));
    await tapAndSettle(tester, findNoteDialogButton('取消'));

    expect(find.byType(AcceptanceNoteDialog), findsNothing);
    expect(fakes.acceptanceApi.setNoteCalls, isEmpty);
  });

  testWidgets('setNote 失敗：顯示「儲存失敗，請重試」', (tester) async {
    final Fakes fakes = Fakes();
    fakes.acceptanceApi.setNoteError = const ApiException(CommonErrorCode.internal);
    await pumpViewWithAcceptances(tester, fakes);

    await tapInAcceptanceCard(tester, findAcceptanceNoteRow(1));
    await tapAndSettle(tester, findNoteDialogButton('確定'));

    expect(fakes.acceptanceApi.setNoteCalls, equals([(feedID: 1, catID: 2, note: '')]));
    expect(find.widgetWithText(SnackBar, '儲存失敗，請重試'), findsOneWidget);
  });
}

void testNavigation() {
  testWidgets('檢視模式按返回：回到上一頁', (tester) async {
    final Fakes fakes = Fakes();
    await pumpViewWithFeed(tester, fakes, currentFeed());
    expectOnDetailScreen();

    await tapBack(tester);

    expectBackToPreviousPage();
  });
}
