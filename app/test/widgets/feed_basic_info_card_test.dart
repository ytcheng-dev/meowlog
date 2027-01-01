import 'package:clock/clock.dart';
import 'dart:ui' show SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/constants/form_mode.dart';
import 'package:meowlog/models/feed.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/date_dialog.dart';
import 'package:meowlog/widgets/feed_basic_info_card.dart';
import 'package:meowlog/widgets/option_chip_group.dart';

void main() {
  group('widgets/feed_basic_info_card', () {
    testHeader();
    testViewContent();
    testInputContent();
    testCallbacks();
    testDatePicker();
    testEndCurrentFeeds();
    testUpdate();
    testLayout();
  });
}

// 日期對話框的範圍以今天計算，需要用到今天的測試都固定在這一天
final DateTime _today = DateTime(2026, 10, 27);

const List<String> _granuleOptions = ['大', '中', '小'];

const String _endCurrentFeedsText = '同時結束其他正在食用的飼料';

// 正在食用：有開始日、沒有結束日
Feed _currentFeed() => Feed(feedID: 1, foodName: '飼料A', startDate: DateTime(2026, 10, 1));

// 所有欄位都有值
Feed _fullFeed() => Feed(
  feedID: 2,
  foodName: '飼料B',
  startDate: DateTime(2026, 9, 1),
  endDate: DateTime(2026, 10, 1),
  feedGranuleOptText: '中',
  note: '備註B'
);

// 囤糧：只有品名
Feed _stockFeed() => Feed(feedID: 3, foodName: '飼料C');

// 其他正在食用的飼料，開始日早於測試裡填上的開始日（10/15）
final List<Feed> _earlierCurrentFeeds = [Feed(feedID: 9, foodName: '飼料Z', startDate: DateTime(2026, 10, 1))];

// 其他正在食用的飼料，開始日晚於測試裡填上的開始日（10/15），勾選項不出現
final List<Feed> _laterCurrentFeeds = [Feed(feedID: 9, foodName: '飼料Z', startDate: DateTime(2026, 10, 20))];

Future<void> pumpFeedBasicInfoCard(
  WidgetTester tester, {
  Feed? feed,
  FormMode mode = FormMode.view,
  List<String> granuleOptions = _granuleOptions,
  List<Feed>? currentFeeds,
  VoidCallback? onEdit,
  ValueChanged<FeedBasicInfoInput>? onSave,
  VoidCallback? onCancel,
  bool isSaving = false,
  FocusNode? foodNameFocusNode
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: FeedBasicInfoCard(
          feed: feed,
          mode: mode,
          granuleOptions: granuleOptions,
          currentFeeds: currentFeeds,
          onEdit: onEdit,
          onSave: onSave,
          onCancel: onCancel,
          isSaving: isSaving,
          foodNameFocusNode: foodNameFocusNode
        )
      )
    )
  );
}

// 以 StatefulBuilder 模擬父層重新 build，State 會沿用，只觸發 didUpdateWidget
class CardParent {
  CardParent(this.feed, this.mode, {this.currentFeeds});

  Feed? feed;
  FormMode mode;
  List<Feed>? currentFeeds;
  late StateSetter _setState;

  Future<void> pump(WidgetTester tester, {ValueChanged<FeedBasicInfoInput>? onSave, VoidCallback? onCancel}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              _setState = setState;
              return FeedBasicInfoCard(
                feed: feed,
                mode: mode,
                granuleOptions: _granuleOptions,
                currentFeeds: currentFeeds,
                onSave: onSave,
                onCancel: onCancel
              );
            }
          )
        )
      )
    );
  }

  // 只更新有傳入的參數
  Future<void> update(WidgetTester tester, {Feed? feed, FormMode? mode}) async {
    _setState(() {
      if (feed != null) this.feed = feed;
      if (mode != null) this.mode = mode;
    });
    await tester.pump();
  }
}

// 以標籤找到欄位；標籤不符（例如多了「 *」）就找不到
Finder findField(String label) {
  return find.byWidgetPredicate((widget) => widget is TextField && widget.decoration?.labelText == label);
}

TextField field(WidgetTester tester, String label) {
  return tester.widget<TextField>(findField(label));
}

String fieldText(WidgetTester tester, String label) {
  return field(tester, label).controller!.text;
}

Finder findIconButton(IconData icon) {
  return find.descendant(of: find.byType(FeedBasicInfoCard), matching: find.widgetWithIcon(IconButton, icon));
}

IconButton iconButton(WidgetTester tester, IconData icon) {
  return tester.widget<IconButton>(findIconButton(icon));
}

Finder findChip(String text) {
  return find.descendant(of: find.byType(FeedBasicInfoCard), matching: find.widgetWithText(ChoiceChip, text));
}

ChoiceChip chip(WidgetTester tester, String text) {
  return tester.widget<ChoiceChip>(findChip(text));
}

// 檢視時顆粒大小那一列的文字；只在疊著看不見晶片的 Stack 底下找，
// 再以 hitTestable 排除看不見晶片的文字（它不能點，文字疊在它上面）
Finder findGranuleText(String text) {
  final Finder row = find.ancestor(of: find.byType(OptionChipGroup), matching: find.byType(Stack)).first;
  return find.descendant(of: row, matching: find.text(text)).hitTestable();
}

// 選項晶片的文字，依畫面上的順序
List<String?> chipTexts(WidgetTester tester) {
  return tester.widgetList<ChoiceChip>(find.byType(ChoiceChip)).map((chip) => (chip.label as Text).data).toList();
}

Finder findEndCurrentFeeds() {
  return find.widgetWithText(CheckboxListTile, _endCurrentFeedsText);
}

bool? isEndCurrentFeedsChecked(WidgetTester tester) {
  return tester.widget<CheckboxListTile>(findEndCurrentFeeds()).value;
}

DateDialog dateDialog(WidgetTester tester) {
  return tester.widget<DateDialog>(find.byType(DateDialog));
}

Finder findDialogButton(String text) {
  return find.descendant(of: find.byType(DateDialog), matching: find.widgetWithText(TextButton, text));
}

Future<void> openDateDialog(WidgetTester tester, String label) async {
  await tester.tap(findField(label), warnIfMissed: false);
  await tester.pumpAndSettle();
}

Future<void> tapDialogButton(WidgetTester tester, String text) async {
  await tester.tap(findDialogButton(text));
  await tester.pumpAndSettle();
}

// 在已開啟的日期對話框點目前月份的某一天，再按「確定」
Future<void> pickDay(WidgetTester tester, String day) async {
  await tester.tap(find.descendant(of: find.byType(CalendarDatePicker), matching: find.text(day)));
  await tester.pumpAndSettle();
  await tapDialogButton(tester, '確定');
}

// 開啟某個日期欄位的對話框，選目前月份的某一天
Future<void> fillDate(WidgetTester tester, String label, String day) async {
  await openDateDialog(tester, label);
  await pickDay(tester, day);
}

Future<void> clearDate(WidgetTester tester, String label) async {
  await openDateDialog(tester, label);
  await tapDialogButton(tester, '清除');
}

void testHeader() {
  testWidgets('顯示「飼料資料」', (tester) async {
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed());

    expect(
      find.descendant(of: find.byType(FeedBasicInfoCard), matching: find.text('飼料資料')),
      findsOneWidget
    );
  });

  testWidgets('檢視模式只有 edit 按鈕，tooltip 為「編輯」', (tester) async {
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed());

    expect(findIconButton(Icons.edit), findsOneWidget);
    expect(iconButton(tester, Icons.edit).tooltip, equals('編輯'));
    expect(findIconButton(Icons.close), findsNothing);
    expect(findIconButton(Icons.check), findsNothing);
  });

  testWidgets('編輯模式有 close（tooltip「取消」）與 check（tooltip「儲存」），check 在右邊', (tester) async {
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed(), mode: FormMode.edit);

    expect(findIconButton(Icons.edit), findsNothing);
    expect(findIconButton(Icons.close), findsOneWidget);
    expect(iconButton(tester, Icons.close).tooltip, equals('取消'));
    expect(findIconButton(Icons.check), findsOneWidget);
    expect(iconButton(tester, Icons.check).tooltip, equals('儲存'));
    expect(tester.getCenter(findIconButton(Icons.check)).dx, greaterThan(tester.getCenter(findIconButton(Icons.close)).dx));
  });

  testWidgets('新增模式只有 check 按鈕，tooltip 為「儲存」', (tester) async {
    await pumpFeedBasicInfoCard(tester, mode: FormMode.create);

    expect(findIconButton(Icons.edit), findsNothing);
    expect(findIconButton(Icons.close), findsNothing);
    expect(findIconButton(Icons.check), findsOneWidget);
    expect(iconButton(tester, Icons.check).tooltip, equals('儲存'));
  });
}

void testViewContent() {
  testWidgets('各欄位顯示飼料的資料，標籤不加星號，日期為 yyyy/MM/dd', (tester) async {
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed());

    expect(fieldText(tester, '品名'), equals('飼料B'));
    expect(fieldText(tester, '開始日'), equals('2026/09/01'));
    expect(fieldText(tester, '結束日'), equals('2026/10/01'));
    expect(fieldText(tester, '備註'), equals('備註B'));
    expect(find.text('顆粒大小'), findsOneWidget);
  });

  testWidgets('沒有值的欄位顯示「—」，顆粒大小也是', (tester) async {
    await pumpFeedBasicInfoCard(tester, feed: _stockFeed());

    expect(fieldText(tester, '開始日'), equals('—'));
    expect(fieldText(tester, '結束日'), equals('—'));
    expect(fieldText(tester, '備註'), equals('—'));
    expect(findGranuleText('—'), findsOneWidget);
  });

  testWidgets('欄位都是唯讀、拿不到焦點、外框不畫線', (tester) async {
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed());

    final Matcher noLine = isA<OutlineInputBorder>().having((border) => border.borderSide.style, 'borderSide.style', BorderStyle.none);
    for (final String label in ['品名', '開始日', '結束日', '備註']) {
      expect(field(tester, label).readOnly, isTrue, reason: label);
      expect(field(tester, label).canRequestFocus, isFalse, reason: label);
      expect(field(tester, label).decoration!.enabledBorder, noLine, reason: label);
      expect(field(tester, label).decoration!.suffixIcon, isNull, reason: label);
    }
  });

  testWidgets('顆粒大小顯示選取的選項文字，沒有看得到、點得到的晶片', (tester) async {
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed());

    expect(findGranuleText('中'), findsOneWidget);
    expect(find.byType(ChoiceChip).hitTestable(), findsNothing);
    expect(find.text('大'), findsNothing);
    expect(find.text('小'), findsNothing);
  });

  testWidgets('顆粒大小的無障礙標示裡沒有晶片，只有選項文字', (tester) async {
    // 測試結束時會檢查 SemanticsHandle 已經釋放，而 addTearDown 在那之後才執行，所以在最後直接釋放
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed());

    // 晶片是單選項目；看不見的晶片被排除時，沒有任何單選項目的節點
    expect(find.semantics.byFlag(SemanticsFlag.isInMutuallyExclusiveGroup), findsNothing);
    // 疊在上面的文字仍讀得到。它會和卡片的其他文字合併成同一個節點的標籤，所以找獨立一行的「中」
    expect(find.semantics.byLabel(RegExp(r'^中$', multiLine: true)), findsOne);

    handle.dispose();
  });

  testWidgets('囤糧（沒有開始日）的結束日不停用', (tester) async {
    await pumpFeedBasicInfoCard(tester, feed: _stockFeed());

    expect(field(tester, '結束日').enabled, isTrue);
  });

  testWidgets('多行的備註完整顯示，欄位不限制行數', (tester) async {
    await pumpFeedBasicInfoCard(
      tester,
      feed: Feed(feedID: 2, foodName: '飼料B', note: '第一行\n第二行\n第三行')
    );

    expect(fieldText(tester, '備註'), equals('第一行\n第二行\n第三行'));
    expect(field(tester, '備註').maxLines, isNull);
    expect(tester.getSize(findField('備註')).height, greaterThan(tester.getSize(findField('品名')).height));
  });

  testWidgets('長品名換行，欄位高度隨行數增加，鍵盤維持單行', (tester) async {
    await pumpFeedBasicInfoCard(tester, feed: Feed(feedID: 2, foodName: '很長的品名' * 10));

    expect(field(tester, '品名').maxLines, isNull);
    expect(field(tester, '品名').keyboardType, equals(TextInputType.text));
    expect(tester.getSize(findField('品名')).height, greaterThan(tester.getSize(findField('開始日')).height));
  });
}

void testInputContent() {
  testWidgets('編輯模式：品名標籤加「 *」，品名與備註可以輸入，日期欄位唯讀、拿不到焦點', (tester) async {
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed(), mode: FormMode.edit);

    expect(findField('品名'), findsNothing);
    expect(findField('品名 *'), findsOneWidget);
    expect(field(tester, '品名 *').readOnly, isFalse);
    expect(field(tester, '品名 *').canRequestFocus, isTrue);
    expect(field(tester, '備註').readOnly, isFalse);
    expect(field(tester, '備註').canRequestFocus, isTrue);
    for (final String label in ['開始日', '結束日']) {
      expect(field(tester, label).readOnly, isTrue, reason: label);
      expect(field(tester, label).canRequestFocus, isFalse, reason: label);
    }
  });

  testWidgets('編輯模式：欄位使用主題的外框，日期欄位沒有圖示', (tester) async {
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed(), mode: FormMode.edit);

    for (final String label in ['品名 *', '開始日', '結束日', '備註']) {
      expect(field(tester, label).decoration!.border, isNull, reason: label);
      expect(field(tester, label).decoration!.enabledBorder, isNull, reason: label);
      expect(field(tester, label).decoration!.suffixIcon, isNull, reason: label);
    }
  });

  testWidgets('編輯模式：欄位顯示目前的資料，顆粒大小選取目前的值', (tester) async {
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed(), mode: FormMode.edit);

    expect(fieldText(tester, '品名 *'), equals('飼料B'));
    expect(fieldText(tester, '開始日'), equals('2026/09/01'));
    expect(fieldText(tester, '結束日'), equals('2026/10/01'));
    expect(fieldText(tester, '備註'), equals('備註B'));
    expect(chip(tester, '中').selected, isTrue);
    expect(chip(tester, '大').selected, isFalse);
    expect(chip(tester, '小').selected, isFalse);
  });

  testWidgets('顆粒大小的晶片照傳入的順序顯示，卡片不排序', (tester) async {
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed(), mode: FormMode.edit, granuleOptions: const ['中', '小', '大']);

    expect(chipTexts(tester), equals(['中', '小', '大']));
  });

  testWidgets('新增模式：欄位是空的，晶片都沒有選取，標籤與外框同編輯模式', (tester) async {
    await pumpFeedBasicInfoCard(tester, mode: FormMode.create);

    expect(fieldText(tester, '品名 *'), isEmpty);
    expect(fieldText(tester, '開始日'), isEmpty);
    expect(fieldText(tester, '結束日'), isEmpty);
    expect(fieldText(tester, '備註'), isEmpty);
    expect(field(tester, '品名 *').readOnly, isFalse);
    expect(field(tester, '品名 *').decoration!.enabledBorder, isNull);
    expect(chipTexts(tester), equals(_granuleOptions));
    for (final String text in _granuleOptions) {
      expect(chip(tester, text).selected, isFalse, reason: text);
    }
  });

  testWidgets('foodNameFocusNode 原樣傳給品名欄位', (tester) async {
    final FocusNode focusNode = FocusNode();
    addTearDown(focusNode.dispose);

    await pumpFeedBasicInfoCard(tester, feed: _fullFeed(), mode: FormMode.edit, foodNameFocusNode: focusNode);

    expect(field(tester, '品名 *').focusNode, same(focusNode));
  });
}

void testCallbacks() {
  testWidgets('按 edit 會呼叫 onEdit', (tester) async {
    int editCount = 0;
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed(), onEdit: () => editCount++);

    await tester.tap(find.byTooltip('編輯'));
    await tester.pump();

    expect(editCount, equals(1));
  });

  testWidgets('編輯模式按 check，onSave 收到所有欄位，品名與備註是原始文字', (tester) async {
    final List<FeedBasicInfoInput> inputs = [];
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed(), mode: FormMode.edit, onSave: inputs.add);

    await tester.enterText(findField('品名 *'), '  飼料X  ');
    await tester.enterText(findField('備註'), '  備註X  ');
    await tester.pump();

    expect(inputs, isEmpty);

    await tester.tap(find.byTooltip('儲存'));
    await tester.pump();

    expect(inputs, hasLength(1));
    expect(inputs.single.foodName, equals('  飼料X  '));
    expect(inputs.single.startDate, equals(DateTime(2026, 9, 1)));
    expect(inputs.single.endDate, equals(DateTime(2026, 10, 1)));
    expect(inputs.single.feedGranuleOptText, equals('中'));
    expect(inputs.single.note, equals('  備註X  '));
    expect(inputs.single.endCurrentFeeds, isFalse);
  });

  testWidgets('新增模式什麼都沒填就按 check，onSave 收到空字串與 null，卡片不檢查', (tester) async {
    final List<FeedBasicInfoInput> inputs = [];
    await pumpFeedBasicInfoCard(tester, mode: FormMode.create, onSave: inputs.add);

    await tester.tap(find.byTooltip('儲存'));
    await tester.pump();

    expect(inputs, hasLength(1));
    expect(inputs.single.foodName, isEmpty);
    expect(inputs.single.startDate, isNull);
    expect(inputs.single.endDate, isNull);
    expect(inputs.single.feedGranuleOptText, isNull);
    expect(inputs.single.note, isEmpty);
    expect(inputs.single.endCurrentFeeds, isFalse);
  });

  testWidgets('點未選取的晶片就選取，再點一次取消選取，onSave 收到對應的值', (tester) async {
    final List<FeedBasicInfoInput> inputs = [];
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed(), mode: FormMode.edit, onSave: inputs.add);

    await tester.tap(findChip('大'));
    await tester.pump();

    expect(chip(tester, '大').selected, isTrue);
    expect(chip(tester, '中').selected, isFalse);

    await tester.tap(find.byTooltip('儲存'));
    await tester.pump();

    expect(inputs.last.feedGranuleOptText, equals('大'));

    await tester.tap(findChip('大'));
    await tester.pump();

    expect(chip(tester, '大').selected, isFalse);

    await tester.tap(find.byTooltip('儲存'));
    await tester.pump();

    expect(inputs.last.feedGranuleOptText, isNull);
  });

  testWidgets('儲存中，check、close 不能按，品名與備註仍可輸入', (tester) async {
    int saveCount = 0;
    int cancelCount = 0;
    await pumpFeedBasicInfoCard(
      tester,
      feed: _fullFeed(),
      mode: FormMode.edit,
      onSave: (input) => saveCount++,
      onCancel: () => cancelCount++,
      isSaving: true
    );

    expect(iconButton(tester, Icons.check).onPressed, isNull);
    expect(iconButton(tester, Icons.close).onPressed, isNull);
    expect(field(tester, '品名 *').readOnly, isFalse);
    expect(field(tester, '備註').readOnly, isFalse);

    await tester.tap(find.byTooltip('儲存'));
    await tester.tap(find.byTooltip('取消'));
    await tester.pump();

    expect(saveCount, equals(0));
    expect(cancelCount, equals(0));
  });

  testWidgets('沒有傳 onSave、onCancel 時，check、close 不能按', (tester) async {
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed(), mode: FormMode.edit);

    expect(iconButton(tester, Icons.check).onPressed, isNull);
    expect(iconButton(tester, Icons.close).onPressed, isNull);
  });

  testWidgets('按 close，先還原成 feed 的資料，再呼叫 onCancel', (tester) async {
    int cancelCount = 0;
    final Map<String, String> textsAtCancel = {};
    await pumpFeedBasicInfoCard(
      tester,
      feed: _fullFeed(),
      mode: FormMode.edit,
      onCancel: () {
        cancelCount++;
        for (final String label in ['品名 *', '開始日', '結束日', '備註']) {
          textsAtCancel[label] = fieldText(tester, label);
        }
      }
    );

    await tester.enterText(findField('品名 *'), '飼料X');
    await tester.enterText(findField('備註'), '備註X');
    await clearDate(tester, '結束日');
    await tester.tap(findChip('大'));
    await tester.pump();

    expect(fieldText(tester, '品名 *'), equals('飼料X'));
    expect(fieldText(tester, '備註'), equals('備註X'));
    expect(fieldText(tester, '結束日'), isEmpty);
    expect(chip(tester, '大').selected, isTrue);

    await tester.tap(find.byTooltip('取消'));
    await tester.pump();

    expect(cancelCount, equals(1));
    expect(textsAtCancel, equals({
      '品名 *': '飼料B',
      '開始日': '2026/09/01',
      '結束日': '2026/10/01',
      '備註': '備註B'
    }));
    expect(chip(tester, '中').selected, isTrue);
    expect(chip(tester, '大').selected, isFalse);
  });
}

void testDatePicker() {
  testWidgets('開始日（沒有結束日）：以欄位目前的日期開啟，最晚是今天，「清除」可以按', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      await pumpFeedBasicInfoCard(tester, feed: _currentFeed(), mode: FormMode.edit);

      await openDateDialog(tester, '開始日');

      expect(dateDialog(tester).initialDate, equals(DateTime(2026, 10, 1)));
      expect(dateDialog(tester).isRequired, isFalse);
      expect(dateDialog(tester).firstDate, isNull);
      expect(dateDialog(tester).lastDate, equals(_today));
      expect(dateDialog(tester).clearDisabledReason, isNull);
      expect(tester.widget<TextButton>(findDialogButton('清除')).onPressed, isNotNull);
    });
  });

  testWidgets('開始日（有結束日）：最晚是結束日，帶入不能清除的原因，「清除」停用', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      await pumpFeedBasicInfoCard(tester, feed: _fullFeed(), mode: FormMode.edit);

      await openDateDialog(tester, '開始日');

      expect(dateDialog(tester).initialDate, equals(DateTime(2026, 9, 1)));
      expect(dateDialog(tester).firstDate, isNull);
      expect(dateDialog(tester).lastDate, equals(DateTime(2026, 10, 1)));
      expect(dateDialog(tester).clearDisabledReason, equals('有結束日時不能清除開始日，請先清除結束日'));
      expect(tester.widget<TextButton>(findDialogButton('清除')).onPressed, isNull);
    });
  });

  testWidgets('清除結束日之後，開始日的對話框不再帶入不能清除的原因', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      await pumpFeedBasicInfoCard(tester, feed: _fullFeed(), mode: FormMode.edit);

      await clearDate(tester, '結束日');
      await openDateDialog(tester, '開始日');

      expect(dateDialog(tester).lastDate, equals(_today));
      expect(dateDialog(tester).clearDisabledReason, isNull);
    });
  });

  testWidgets('結束日：最早是開始日，最晚是今天', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      await pumpFeedBasicInfoCard(tester, feed: _fullFeed(), mode: FormMode.edit);

      await openDateDialog(tester, '結束日');

      expect(dateDialog(tester).initialDate, equals(DateTime(2026, 10, 1)));
      expect(dateDialog(tester).isRequired, isFalse);
      expect(dateDialog(tester).firstDate, equals(DateTime(2026, 9, 1)));
      expect(dateDialog(tester).lastDate, equals(_today));
    });
  });

  testWidgets('選另一天再按「確定」，欄位顯示新日期，儲存時送出新日期', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final List<FeedBasicInfoInput> inputs = [];
      await pumpFeedBasicInfoCard(tester, feed: _fullFeed(), mode: FormMode.edit, onSave: inputs.add);

      await fillDate(tester, '結束日', '15');

      expect(find.byType(DateDialog), findsNothing);
      expect(fieldText(tester, '結束日'), equals('2026/10/15'));

      await fillDate(tester, '開始日', '5');

      expect(fieldText(tester, '開始日'), equals('2026/09/05'));

      await tester.tap(find.byTooltip('儲存'));
      await tester.pump();

      expect(inputs.single.startDate, equals(DateTime(2026, 9, 5)));
      expect(inputs.single.endDate, equals(DateTime(2026, 10, 15)));
    });
  });

  testWidgets('按「清除」，欄位變成空的，儲存時送出 null', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final List<FeedBasicInfoInput> inputs = [];
      await pumpFeedBasicInfoCard(tester, feed: _fullFeed(), mode: FormMode.edit, onSave: inputs.add);

      await clearDate(tester, '結束日');

      expect(fieldText(tester, '結束日'), isEmpty);

      await clearDate(tester, '開始日');

      expect(fieldText(tester, '開始日'), isEmpty);

      await tester.tap(find.byTooltip('儲存'));
      await tester.pump();

      expect(inputs.single.startDate, isNull);
      expect(inputs.single.endDate, isNull);
    });
  });

  testWidgets('按「取消」，欄位不變', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      await pumpFeedBasicInfoCard(tester, feed: _fullFeed(), mode: FormMode.edit);

      await openDateDialog(tester, '結束日');
      await tester.tap(find.descendant(of: find.byType(CalendarDatePicker), matching: find.text('15')));
      await tester.pumpAndSettle();
      await tapDialogButton(tester, '取消');

      expect(fieldText(tester, '結束日'), equals('2026/10/01'));
    });
  });

  testWidgets('編輯模式開始日是空的時候，結束日停用、點了不開對話框；填上開始日後可以點', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      await pumpFeedBasicInfoCard(tester, feed: _stockFeed(), mode: FormMode.edit);

      expect(field(tester, '結束日').enabled, isFalse);

      await openDateDialog(tester, '結束日');

      expect(find.byType(DateDialog), findsNothing);

      await fillDate(tester, '開始日', '15');

      expect(field(tester, '結束日').enabled, isTrue);

      await openDateDialog(tester, '結束日');

      expect(find.byType(DateDialog), findsOneWidget);
    });
  });

  testWidgets('新增模式開始日是空的時候，結束日停用', (tester) async {
    await pumpFeedBasicInfoCard(tester, mode: FormMode.create);

    expect(field(tester, '結束日').enabled, isFalse);
  });

  testWidgets('清除開始日之後，結束日停用', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      await pumpFeedBasicInfoCard(tester, feed: _currentFeed(), mode: FormMode.edit);

      expect(field(tester, '結束日').enabled, isTrue);

      await clearDate(tester, '開始日');

      expect(field(tester, '結束日').enabled, isFalse);
    });
  });

  testWidgets('檢視模式點日期欄位，不會開啟日期對話框', (tester) async {
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed());

    await openDateDialog(tester, '開始日');

    expect(find.byType(DateDialog), findsNothing);

    await openDateDialog(tester, '結束日');

    expect(find.byType(DateDialog), findsNothing);
  });
}

void testEndCurrentFeeds() {
  testWidgets('新增模式填上開始日後出現，預設勾選', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      await pumpFeedBasicInfoCard(tester, mode: FormMode.create, currentFeeds: _earlierCurrentFeeds);

      expect(findEndCurrentFeeds(), findsNothing);

      await fillDate(tester, '開始日', '15');

      expect(findEndCurrentFeeds(), findsOneWidget);
      expect(isEndCurrentFeedsChecked(tester), isTrue);
    });
  });

  testWidgets('勾選框在左邊，contentPadding 為 0，visualDensity 為 compact', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      await pumpFeedBasicInfoCard(tester, mode: FormMode.create, currentFeeds: _earlierCurrentFeeds);
      await fillDate(tester, '開始日', '15');

      final CheckboxListTile tile = tester.widget<CheckboxListTile>(findEndCurrentFeeds());
      expect(tile.controlAffinity, equals(ListTileControlAffinity.leading));
      expect(tile.contentPadding, equals(EdgeInsets.zero));
      expect(tile.visualDensity, equals(VisualDensity.compact));
    });
  });

  testWidgets('方框和日期欄位、方框和文字的距離都約 15dp', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      await pumpFeedBasicInfoCard(tester, mode: FormMode.create, currentFeeds: _earlierCurrentFeeds);
      await fillDate(tester, '開始日', '15');

      // 方框的邊長是 Checkbox.width，在 Checkbox 的範圍裡置中
      final Rect box = Rect.fromCenter(center: tester.getCenter(find.byType(Checkbox)), width: Checkbox.width, height: Checkbox.width);
      final double dateBottom = tester.getBottomLeft(findField('開始日')).dy;
      final double titleLeft = tester.getTopLeft(find.text(_endCurrentFeedsText)).dx;

      expect(box.top - dateBottom, closeTo(15, 1));
      expect(titleLeft - box.right, closeTo(15, 1));
    });
  });

  testWidgets('切回檢視模式就不出現', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final CardParent parent = CardParent(null, FormMode.create, currentFeeds: _earlierCurrentFeeds);
      await parent.pump(tester);
      await tester.enterText(findField('品名 *'), '飼料D');
      await fillDate(tester, '開始日', '15');

      expect(findEndCurrentFeeds(), findsOneWidget);

      await parent.update(tester, mode: FormMode.view);

      expect(findEndCurrentFeeds(), findsNothing);
    });
  });

  testWidgets('日期每次改變後重新判斷：填上結束日就消失，清除結束日又出現', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      await pumpFeedBasicInfoCard(tester, mode: FormMode.create, currentFeeds: _earlierCurrentFeeds);
      await fillDate(tester, '開始日', '15');

      expect(findEndCurrentFeeds(), findsOneWidget);

      await fillDate(tester, '結束日', '20');

      expect(findEndCurrentFeeds(), findsNothing);

      await clearDate(tester, '結束日');

      expect(findEndCurrentFeeds(), findsOneWidget);
    });
  });

  testWidgets('點整列可以取消勾選；消失又出現時，維持取消勾選', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      await pumpFeedBasicInfoCard(tester, mode: FormMode.create, currentFeeds: _earlierCurrentFeeds);
      await fillDate(tester, '開始日', '15');

      await tester.tap(find.text(_endCurrentFeedsText));
      await tester.pump();

      expect(isEndCurrentFeedsChecked(tester), isFalse);

      await fillDate(tester, '結束日', '20');

      expect(findEndCurrentFeeds(), findsNothing);

      await clearDate(tester, '結束日');

      expect(findEndCurrentFeeds(), findsOneWidget);
      expect(isEndCurrentFeedsChecked(tester), isFalse);
    });
  });

  testWidgets('切回檢視、再進入編輯模式時，重設為勾選', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final CardParent parent = CardParent(_stockFeed(), FormMode.view, currentFeeds: _earlierCurrentFeeds);
      await parent.pump(tester);
      await parent.update(tester, mode: FormMode.edit);
      await fillDate(tester, '開始日', '15');
      await tester.tap(find.text(_endCurrentFeedsText));
      await tester.pump();

      expect(isEndCurrentFeedsChecked(tester), isFalse);

      // 父層的 feed 仍是囤糧，所以再進入編輯時，開始日仍是這次才填上的
      await parent.update(tester, mode: FormMode.view);

      expect(findEndCurrentFeeds(), findsNothing);

      await parent.update(tester, mode: FormMode.edit);

      expect(findEndCurrentFeeds(), findsOneWidget);
      expect(isEndCurrentFeedsChecked(tester), isTrue);
    });
  });

  testWidgets('正在食用的飼料還沒讀到（currentFeeds 是 null）時出現', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      await pumpFeedBasicInfoCard(tester, mode: FormMode.create);
      await fillDate(tester, '開始日', '15');

      expect(findEndCurrentFeeds(), findsOneWidget);
    });
  });

  testWidgets('其他正在食用的飼料都晚於這款的開始日時不出現', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      await pumpFeedBasicInfoCard(tester, mode: FormMode.create, currentFeeds: _laterCurrentFeeds);
      await fillDate(tester, '開始日', '15');

      expect(findEndCurrentFeeds(), findsNothing);
    });
  });

  testWidgets('onSave 的 endCurrentFeeds：出現而且勾選時 true，取消勾選時 false', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final List<FeedBasicInfoInput> inputs = [];
      await pumpFeedBasicInfoCard(tester, mode: FormMode.create, currentFeeds: _earlierCurrentFeeds, onSave: inputs.add);
      await fillDate(tester, '開始日', '15');

      await tester.tap(find.byTooltip('儲存'));
      await tester.pump();

      expect(inputs.last.endCurrentFeeds, isTrue);

      await tester.tap(find.text(_endCurrentFeedsText));
      await tester.pump();
      await tester.tap(find.byTooltip('儲存'));
      await tester.pump();

      expect(inputs.last.endCurrentFeeds, isFalse);
    });
  });

  testWidgets('onSave 的 endCurrentFeeds：沒有出現時 false，即使勾選的狀態是勾選', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final List<FeedBasicInfoInput> inputs = [];
      await pumpFeedBasicInfoCard(tester, mode: FormMode.create, currentFeeds: _earlierCurrentFeeds, onSave: inputs.add);
      await fillDate(tester, '開始日', '15');

      expect(isEndCurrentFeedsChecked(tester), isTrue);

      await fillDate(tester, '結束日', '20');

      expect(findEndCurrentFeeds(), findsNothing);

      await tester.tap(find.byTooltip('儲存'));
      await tester.pump();

      expect(inputs.single.endCurrentFeeds, isFalse);
    });
  });
}

void testUpdate() {
  testWidgets('檢視中傳入新的 feed，顯示內容跟著更新', (tester) async {
    final CardParent parent = CardParent(_fullFeed(), FormMode.view);
    await parent.pump(tester);

    expect(fieldText(tester, '品名'), equals('飼料B'));

    await parent.update(tester, feed: Feed(feedID: 2, foodName: '飼料X', startDate: DateTime(2026, 8, 1), feedGranuleOptText: '小', note: '備註X'));

    expect(fieldText(tester, '品名'), equals('飼料X'));
    expect(fieldText(tester, '開始日'), equals('2026/08/01'));
    expect(fieldText(tester, '結束日'), equals('—'));
    expect(fieldText(tester, '備註'), equals('備註X'));
    expect(findGranuleText('小'), findsOneWidget);

    // 有值換成沒有值
    await parent.update(tester, feed: Feed(feedID: 2, foodName: '飼料X'));

    expect(fieldText(tester, '開始日'), equals('—'));
    expect(fieldText(tester, '備註'), equals('—'));
    expect(findGranuleText('—'), findsOneWidget);
  });

  testWidgets('檢視中更新後再進入編輯，欄位與日期對話框用新的資料', (tester) async {
    final CardParent parent = CardParent(_fullFeed(), FormMode.view);
    await parent.pump(tester);
    await parent.update(tester, feed: Feed(feedID: 2, foodName: '飼料X', startDate: DateTime(2026, 8, 1), note: '備註X'));
    await parent.update(tester, mode: FormMode.edit);

    expect(fieldText(tester, '品名 *'), equals('飼料X'));
    expect(fieldText(tester, '結束日'), isEmpty);
    expect(fieldText(tester, '備註'), equals('備註X'));

    await openDateDialog(tester, '開始日');

    expect(dateDialog(tester).initialDate, equals(DateTime(2026, 8, 1)));
  });

  testWidgets('檢視 → 編輯：沒有值的欄位，「—」換成空的', (tester) async {
    final CardParent parent = CardParent(_stockFeed(), FormMode.view);
    await parent.pump(tester);

    expect(fieldText(tester, '備註'), equals('—'));

    await parent.update(tester, mode: FormMode.edit);

    expect(fieldText(tester, '品名 *'), equals('飼料C'));
    expect(fieldText(tester, '開始日'), isEmpty);
    expect(fieldText(tester, '結束日'), isEmpty);
    expect(fieldText(tester, '備註'), isEmpty);
  });

  testWidgets('編輯中傳入新的 feed，不覆蓋輸入內容', (tester) async {
    final CardParent parent = CardParent(_fullFeed(), FormMode.view);
    await parent.pump(tester);
    await parent.update(tester, mode: FormMode.edit);

    await tester.enterText(findField('品名 *'), '飼料C');
    await tester.enterText(findField('備註'), '備註C');
    await clearDate(tester, '結束日');
    await tester.tap(findChip('大'));
    await tester.pump();

    await parent.update(tester, feed: Feed(feedID: 2, foodName: '飼料X', startDate: DateTime(2026, 8, 1), endDate: DateTime(2026, 9, 1), feedGranuleOptText: '小', note: '備註X'));

    expect(fieldText(tester, '品名 *'), equals('飼料C'));
    expect(fieldText(tester, '開始日'), equals('2026/09/01'));
    expect(fieldText(tester, '結束日'), isEmpty);
    expect(fieldText(tester, '備註'), equals('備註C'));
    expect(chip(tester, '大').selected, isTrue);
  });

  testWidgets('編輯 → 檢視：不讀 feed，品名與備註去掉前後空白，沒有值換成「—」', (tester) async {
    final CardParent parent = CardParent(_fullFeed(), FormMode.view);
    await parent.pump(tester);
    await parent.update(tester, mode: FormMode.edit);

    await tester.enterText(findField('品名 *'), '  飼料C  ');
    await tester.enterText(findField('備註'), '   ');
    await clearDate(tester, '結束日');
    await tester.tap(findChip('大'));
    await tester.pump();

    // 父層的 feed 仍是飼料B
    await parent.update(tester, mode: FormMode.view);

    expect(fieldText(tester, '品名'), equals('飼料C'));
    expect(fieldText(tester, '開始日'), equals('2026/09/01'));
    expect(fieldText(tester, '結束日'), equals('—'));
    expect(fieldText(tester, '備註'), equals('—'));
    expect(findGranuleText('大'), findsOneWidget);

    // 再進入編輯時，空的備註不會變成「—」
    await parent.update(tester, mode: FormMode.edit);

    expect(fieldText(tester, '備註'), isEmpty);
  });

  testWidgets('編輯 → 檢視：備註去掉前後空白後保留內容', (tester) async {
    final CardParent parent = CardParent(_fullFeed(), FormMode.view);
    await parent.pump(tester);
    await parent.update(tester, mode: FormMode.edit);

    await tester.enterText(findField('備註'), '  備註C  ');
    await parent.update(tester, mode: FormMode.view);

    expect(fieldText(tester, '備註'), equals('備註C'));

    await parent.update(tester, mode: FormMode.edit);

    expect(fieldText(tester, '備註'), equals('備註C'));
  });

  testWidgets('按 close 後切回檢視，欄位顯示 feed 的資料', (tester) async {
    final CardParent parent = CardParent(_fullFeed(), FormMode.view);
    int cancelCount = 0;
    await parent.pump(tester, onCancel: () => cancelCount++);
    await parent.update(tester, mode: FormMode.edit);

    await tester.enterText(findField('品名 *'), '飼料C');
    await tester.enterText(findField('備註'), '備註C');
    await clearDate(tester, '結束日');
    await tester.tap(findChip('大'));
    await tester.pump();

    await tester.tap(find.byTooltip('取消'));
    await tester.pump();

    expect(cancelCount, equals(1));
    expect(fieldText(tester, '品名 *'), equals('飼料B'));
    expect(fieldText(tester, '結束日'), equals('2026/10/01'));

    // 畫面收到 onCancel 後切回檢視
    await parent.update(tester, mode: FormMode.view);

    expect(fieldText(tester, '品名'), equals('飼料B'));
    expect(fieldText(tester, '開始日'), equals('2026/09/01'));
    expect(fieldText(tester, '結束日'), equals('2026/10/01'));
    expect(fieldText(tester, '備註'), equals('備註B'));
    expect(findGranuleText('中'), findsOneWidget);
  });

  testWidgets('新增 → 檢視（卡片沒有重建）：比照編輯 → 檢視，不讀 feed', (tester) async {
    await withClock(Clock.fixed(_today), () async {
      final CardParent parent = CardParent(null, FormMode.create);
      await parent.pump(tester);

      await tester.enterText(findField('品名 *'), '  飼料D  ');
      await tester.enterText(findField('備註'), '備註D');
      await fillDate(tester, '開始日', '15');
      await tester.tap(findChip('小'));
      await tester.pump();

      // 傳入和輸入內容不同的 feed，確認沒有讀它
      await parent.update(tester, feed: _fullFeed(), mode: FormMode.view);

      expect(fieldText(tester, '品名'), equals('飼料D'));
      expect(fieldText(tester, '開始日'), equals('2026/10/15'));
      expect(fieldText(tester, '結束日'), equals('—'));
      expect(fieldText(tester, '備註'), equals('備註D'));
      expect(findGranuleText('小'), findsOneWidget);
    });
  });
}

void testLayout() {
  Offset textTopLeft(WidgetTester tester, String label) {
    return tester.getTopLeft(find.descendant(of: findField(label), matching: find.byType(EditableText)));
  }

  Offset labelTopLeft(WidgetTester tester, String label) {
    return tester.getTopLeft(find.descendant(of: findField(label), matching: find.text(label)));
  }

  testWidgets('檢視 → 編輯：各欄位的文字與標籤位置不變', (tester) async {
    final CardParent parent = CardParent(_fullFeed(), FormMode.view);
    await parent.pump(tester);

    final Map<String, Offset> texts = {
      for (final String label in ['品名', '開始日', '結束日', '備註']) label: textTopLeft(tester, label)
    };
    final Map<String, Offset> labels = {
      for (final String label in ['品名', '開始日', '結束日', '備註']) label: labelTopLeft(tester, label)
    };

    await parent.update(tester, mode: FormMode.edit);

    expect(textTopLeft(tester, '品名 *'), equals(texts['品名']));
    expect(labelTopLeft(tester, '品名 *'), equals(labels['品名']));
    for (final String label in ['開始日', '結束日', '備註']) {
      expect(textTopLeft(tester, label), equals(texts[label]), reason: label);
      expect(labelTopLeft(tester, label), equals(labels[label]), reason: label);
    }
  });

  testWidgets('檢視 → 編輯：顆粒大小這一列的高度不變，多行的備註也不位移', (tester) async {
    final CardParent parent = CardParent(
      Feed(feedID: 2, foodName: '飼料B', startDate: DateTime(2026, 9, 1), feedGranuleOptText: '中', note: '第一行\n第二行'),
      FormMode.view
    );
    await parent.pump(tester);

    final Offset noteTopLeft = tester.getTopLeft(findField('備註'));
    final Size noteSize = tester.getSize(findField('備註'));

    await parent.update(tester, mode: FormMode.edit);

    expect(tester.getTopLeft(findField('備註')), equals(noteTopLeft));
    expect(tester.getSize(findField('備註')), equals(noteSize));
  });

  testWidgets('檢視時沒有選取顆粒大小（顯示「—」），這一列的高度也和晶片相同', (tester) async {
    final CardParent parent = CardParent(Feed(feedID: 2, foodName: '飼料B', startDate: DateTime(2026, 9, 1)), FormMode.view);
    await parent.pump(tester);

    final Offset noteTopLeft = tester.getTopLeft(findField('備註'));

    await parent.update(tester, mode: FormMode.edit);

    expect(tester.getTopLeft(findField('備註')), equals(noteTopLeft));
  });

  testWidgets('顆粒大小的標籤和選項文字，與品名的標籤和值左邊對齊', (tester) async {
    await pumpFeedBasicInfoCard(tester, feed: _fullFeed());

    expect(tester.getTopLeft(find.text('顆粒大小')).dx, equals(labelTopLeft(tester, '品名').dx));
    expect(tester.getTopLeft(findGranuleText('中')).dx, equals(textTopLeft(tester, '品名').dx));
  });

  testWidgets('檢視 → 編輯：顆粒大小的標籤位置不變，晶片的左邊和品名的外框對齊', (tester) async {
    final CardParent parent = CardParent(_fullFeed(), FormMode.view);
    await parent.pump(tester);

    final Offset granuleLabel = tester.getTopLeft(find.text('顆粒大小'));

    await parent.update(tester, mode: FormMode.edit);

    expect(tester.getTopLeft(find.text('顆粒大小')), equals(granuleLabel));
    expect(tester.getTopLeft(find.byType(ChoiceChip).first).dx, equals(tester.getTopLeft(findField('品名 *')).dx));
  });
}
