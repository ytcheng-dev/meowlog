import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/models/cat.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/view_data/cat_acceptance_data.dart';
import 'package:meowlog/widgets/acceptance_note_dialog.dart';
import 'package:meowlog/widgets/feed_acceptance_card.dart';
import 'package:meowlog/widgets/option_chip_group.dart';

void main() {
  group('widgets/feed_acceptance_card', () {
    testHeader();
    testEmpty();
    testRows();
    testAcceptance();
    testNote();
    testDisabled();
    testSemantics();
  });
}

const List<String> acceptanceOptions = ['超級不愛', '不愛', '普通', '喜歡'];
const String note = '吃幾口就走開';

// 傳入的順序不是 catID 由小到大，用來確認卡片照傳入的順序顯示
final List<CatAcceptanceData> defaultRows = [
  // 有評價、有備註
  CatAcceptanceData(cat: Cat(catID: 1, name: '小花', isArchived: false), acceptanceOptText: '喜歡', note: note),
  // 沒有評價、沒有備註
  CatAcceptanceData(cat: Cat(catID: 3, name: '小黑', isArchived: false), acceptanceOptText: null, note: null),
  // 已封存、有評價、沒有備註
  CatAcceptanceData(cat: Cat(catID: 2, name: '小白', isArchived: true), acceptanceOptText: '普通', note: null)
];

// 記錄 callback 收到的參數
class CardCallbacks {
  final List<(int, String?)> selected = [];
  final List<(int, String)> notes = [];
}

Future<CardCallbacks> pumpFeedAcceptanceCard(WidgetTester tester, {List<CatAcceptanceData>? rows, bool isEnabled = true}) async {
  final CardCallbacks callbacks = CardCallbacks();

  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: SingleChildScrollView(
          child: FeedAcceptanceCard(
            rows: rows ?? defaultRows,
            acceptanceOptions: acceptanceOptions,
            isEnabled: isEnabled,
            onAcceptanceSelected: (catID, acceptanceOptText) => callbacks.selected.add((catID, acceptanceOptText)),
            onNoteSubmitted: (catID, note) => callbacks.notes.add((catID, note))
          )
        )
      )
    )
  );

  return callbacks;
}

// 貓名用 Text.rich，已封存的貓後面接著 inventory_2 的 WidgetSpan，所以用包含的方式找
Finder findName(String name) => find.textContaining(name);

// 第 index 隻貓的晶片組
Finder findChipGroup(int index) => find.byType(OptionChipGroup).at(index);

Finder findChip(int index, String text) {
  return find.descendant(of: findChipGroup(index), matching: find.widgetWithText(ChoiceChip, text));
}

// 第 index 隻貓的備註列：標籤「備註」往上最近的 InkWell
Finder findNoteRow(int index) {
  return find.ancestor(of: find.text('備註').at(index), matching: find.byType(InkWell)).first;
}

List<String?> chipTexts(WidgetTester tester, int index) {
  return tester
      .widgetList<ChoiceChip>(find.descendant(of: findChipGroup(index), matching: find.byType(ChoiceChip)))
      .map((chip) => (chip.label as Text).data)
      .toList();
}

List<String?> selectedChipTexts(WidgetTester tester, int index) {
  return tester
      .widgetList<ChoiceChip>(find.descendant(of: findChipGroup(index), matching: find.byType(ChoiceChip)))
      .where((chip) => chip.selected)
      .map((chip) => (chip.label as Text).data)
      .toList();
}

Finder findDialogButton(String text) {
  return find.descendant(of: find.byType(AcceptanceNoteDialog), matching: find.widgetWithText(TextButton, text));
}

AcceptanceNoteDialog noteDialog(WidgetTester tester) => tester.widget<AcceptanceNoteDialog>(find.byType(AcceptanceNoteDialog));

void testHeader() {
  testWidgets('顯示標題「接受度」', (tester) async {
    await pumpFeedAcceptanceCard(tester);

    expect(find.text('接受度'), findsOneWidget);
  });
}

void testEmpty() {
  testWidgets('沒有貓時，顯示「目前沒有可以評分的貓」，沒有晶片與備註列', (tester) async {
    await pumpFeedAcceptanceCard(tester, rows: const []);

    expect(find.text('目前沒有可以評分的貓'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('備註'), findsNothing);
  });

  testWidgets('有貓時，不顯示「目前沒有可以評分的貓」', (tester) async {
    await pumpFeedAcceptanceCard(tester);

    expect(find.text('目前沒有可以評分的貓'), findsNothing);
  });
}

void testRows() {
  testWidgets('依傳入的順序由上到下顯示貓名，不重新排序', (tester) async {
    await pumpFeedAcceptanceCard(tester);

    final double huaTop = tester.getTopLeft(findName('小花')).dy;
    final double heiTop = tester.getTopLeft(findName('小黑')).dy;
    final double baiTop = tester.getTopLeft(findName('小白')).dy;

    expect(huaTop, lessThan(heiTop));
    expect(heiTop, lessThan(baiTop));
  });

  testWidgets('只有已封存的貓，貓名後面有 inventory_2，無障礙標籤「已封存」，不是按鈕', (tester) async {
    await pumpFeedAcceptanceCard(tester);

    expect(find.byIcon(Icons.inventory_2), findsOneWidget);
    expect(find.descendant(of: findName('小白'), matching: find.byIcon(Icons.inventory_2)), findsOneWidget);
    expect(tester.widget<Icon>(find.byIcon(Icons.inventory_2)).semanticLabel, equals('已封存'));
    expect(find.ancestor(of: find.byIcon(Icons.inventory_2), matching: find.byType(InkWell)), findsNothing);
  });

  testWidgets('每隻貓的晶片依傳入的選項順序顯示', (tester) async {
    await pumpFeedAcceptanceCard(tester);

    for (int i = 0; i < defaultRows.length; i++) {
      expect(chipTexts(tester, i), equals(acceptanceOptions), reason: '第 $i 隻貓');
    }
  });

  testWidgets('選取的晶片對應這隻貓的接受度，沒有評價時都不選取', (tester) async {
    await pumpFeedAcceptanceCard(tester);

    expect(selectedChipTexts(tester, 0), equals(['喜歡']));
    expect(selectedChipTexts(tester, 1), isEmpty);
    expect(selectedChipTexts(tester, 2), equals(['普通']));
  });

  testWidgets('每隻貓都有備註列；有備註時顯示備註，沒有備註時顯示「—」', (tester) async {
    await pumpFeedAcceptanceCard(tester);

    expect(find.text('備註'), findsNWidgets(defaultRows.length));
    expect(find.descendant(of: findNoteRow(0), matching: find.text(note)), findsOneWidget);
    expect(find.descendant(of: findNoteRow(1), matching: find.text('—')), findsOneWidget);
    expect(find.descendant(of: findNoteRow(2), matching: find.text('—')), findsOneWidget);
  });
}

void testAcceptance() {
  testWidgets('點未選取的晶片，回報這隻貓的 catID 與晶片的文字', (tester) async {
    final CardCallbacks callbacks = await pumpFeedAcceptanceCard(tester);

    await tester.tap(findChip(0, '普通'));
    await tester.pump();

    expect(callbacks.selected, equals([(1, '普通')]));
  });

  testWidgets('點已選取的晶片，回報這隻貓的 catID 與 null', (tester) async {
    final CardCallbacks callbacks = await pumpFeedAcceptanceCard(tester);

    await tester.tap(findChip(0, '喜歡'));
    await tester.pump();

    expect(callbacks.selected, equals([(1, null)]));
  });

  testWidgets('點其他貓的晶片，回報的是那一隻貓的 catID；已封存的貓也可以評分', (tester) async {
    final CardCallbacks callbacks = await pumpFeedAcceptanceCard(tester);

    await tester.tap(findChip(1, '不愛'));
    await tester.pump();
    expect(callbacks.selected, equals([(3, '不愛')]));

    await tester.tap(findChip(2, '普通'));
    await tester.pump();
    expect(callbacks.selected, equals([(3, '不愛'), (2, null)]));
  });

  testWidgets('回報後資料沒有更新時，選取的晶片不變', (tester) async {
    final CardCallbacks callbacks = await pumpFeedAcceptanceCard(tester);

    await tester.tap(findChip(1, '不愛'));
    await tester.pump();

    expect(callbacks.selected, equals([(3, '不愛')]));
    expect(selectedChipTexts(tester, 1), isEmpty);
  });
}

void testNote() {
  testWidgets('點備註文字，開啟這隻貓的備註對話框，帶入目前的備註', (tester) async {
    await pumpFeedAcceptanceCard(tester);

    await tester.tap(find.descendant(of: findNoteRow(0), matching: find.text(note)));
    await tester.pumpAndSettle();

    expect(find.byType(AcceptanceNoteDialog), findsOneWidget);
    expect(noteDialog(tester).catName, equals('小花'));
    expect(noteDialog(tester).note, equals(note));
  });

  testWidgets('點標籤「備註」，開啟這隻貓的備註對話框；沒有備註時帶入 null', (tester) async {
    await pumpFeedAcceptanceCard(tester);

    await tester.tap(find.text('備註').at(1));
    await tester.pumpAndSettle();

    expect(find.byType(AcceptanceNoteDialog), findsOneWidget);
    expect(noteDialog(tester).catName, equals('小黑'));
    expect(noteDialog(tester).note, isNull);
  });

  testWidgets('點 edit 圖示，開啟這隻貓的備註對話框', (tester) async {
    await pumpFeedAcceptanceCard(tester);

    await tester.tap(find.descendant(of: findNoteRow(2), matching: find.byIcon(Icons.edit)));
    await tester.pumpAndSettle();

    expect(find.byType(AcceptanceNoteDialog), findsOneWidget);
    expect(noteDialog(tester).catName, equals('小白'));
  });

  testWidgets('修改後按「確定」，回報這隻貓的 catID 與原始文字（不去掉前後空白）', (tester) async {
    final CardCallbacks callbacks = await pumpFeedAcceptanceCard(tester);

    await tester.tap(findNoteRow(1));
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of: find.byType(AcceptanceNoteDialog), matching: find.byType(TextField)), '  很喜歡  ');
    await tester.pump();

    // 輸入時還沒有回報
    expect(callbacks.notes, isEmpty);

    await tester.tap(findDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(find.byType(AcceptanceNoteDialog), findsNothing);
    expect(callbacks.notes, equals([(3, '  很喜歡  ')]));
  });

  testWidgets('沒有修改直接按「確定」，回報原本的備註', (tester) async {
    final CardCallbacks callbacks = await pumpFeedAcceptanceCard(tester);

    await tester.tap(findNoteRow(0));
    await tester.pumpAndSettle();
    await tester.tap(findDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(callbacks.notes, equals([(1, note)]));
  });

  testWidgets('按「取消」，不回報', (tester) async {
    final CardCallbacks callbacks = await pumpFeedAcceptanceCard(tester);

    await tester.tap(findNoteRow(0));
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of: find.byType(AcceptanceNoteDialog), matching: find.byType(TextField)), '新的備註');
    await tester.pump();
    await tester.tap(findDialogButton('取消'));
    await tester.pumpAndSettle();

    expect(find.byType(AcceptanceNoteDialog), findsNothing);
    expect(callbacks.notes, isEmpty);
  });

  testWidgets('備註列的高度至少 48dp', (tester) async {
    await pumpFeedAcceptanceCard(tester);

    for (int i = 0; i < defaultRows.length; i++) {
      expect(tester.getSize(findNoteRow(i)).height, greaterThanOrEqualTo(48), reason: '第 $i 隻貓');
    }
  });
}

void testDisabled() {
  testWidgets('停用時，晶片停用，點了不回報', (tester) async {
    final CardCallbacks callbacks = await pumpFeedAcceptanceCard(tester, isEnabled: false);

    for (final ChoiceChip chip in tester.widgetList<ChoiceChip>(find.byType(ChoiceChip))) {
      expect(chip.isEnabled, isFalse);
    }

    await tester.tap(findChip(0, '普通'));
    await tester.pump();

    expect(callbacks.selected, isEmpty);
  });

  testWidgets('停用時，晶片仍然顯示選取的是哪一個', (tester) async {
    await pumpFeedAcceptanceCard(tester, isEnabled: false);

    expect(selectedChipTexts(tester, 0), equals(['喜歡']));
    expect(selectedChipTexts(tester, 1), isEmpty);
    expect(selectedChipTexts(tester, 2), equals(['普通']));
  });

  testWidgets('停用時，點備註列不開啟對話框', (tester) async {
    final CardCallbacks callbacks = await pumpFeedAcceptanceCard(tester, isEnabled: false);

    await tester.tap(findNoteRow(0));
    await tester.pumpAndSettle();

    expect(find.byType(AcceptanceNoteDialog), findsNothing);
    expect(callbacks.notes, isEmpty);
  });

  testWidgets('停用時，貓名、inventory_2 與備註照常顯示', (tester) async {
    await pumpFeedAcceptanceCard(tester, isEnabled: false);

    expect(findName('小花'), findsOneWidget);
    expect(find.byIcon(Icons.inventory_2), findsOneWidget);
    expect(find.descendant(of: findNoteRow(0), matching: find.text(note)), findsOneWidget);
    expect(find.descendant(of: findNoteRow(1), matching: find.text('—')), findsOneWidget);
  });
}

void testSemantics() {
  testWidgets('有備註時，備註列是啟用的按鈕，標籤是「編輯<貓名>的備註」接上備註內容', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpFeedAcceptanceCard(tester);

    expect(
      tester.getSemantics(findNoteRow(0)),
      isSemantics(label: '編輯小花的備註\n$note', isButton: true, hasEnabledState: true, isEnabled: true, hasTapAction: true)
    );
    handle.dispose();
  });

  testWidgets('沒有備註時，標籤接上「沒有備註」，不唸「—」', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpFeedAcceptanceCard(tester);

    expect(
      tester.getSemantics(findNoteRow(1)),
      isSemantics(label: '編輯小黑的備註\n沒有備註', isButton: true, hasEnabledState: true, isEnabled: true, hasTapAction: true)
    );
    expect(find.semantics.byLabel(RegExp(r'^—$', multiLine: true)), findsNothing);
    handle.dispose();
  });

  testWidgets('標籤「備註」不唸', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpFeedAcceptanceCard(tester);

    expect(find.semantics.byLabel(RegExp(r'^備註$', multiLine: true)), findsNothing);
    handle.dispose();
  });

  testWidgets('停用時，備註列是已停用的按鈕，沒有點擊動作', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpFeedAcceptanceCard(tester, isEnabled: false);

    expect(
      tester.getSemantics(findNoteRow(0)),
      isSemantics(label: '編輯小花的備註\n$note', isButton: true, hasEnabledState: true, isEnabled: false, hasTapAction: false)
    );
    handle.dispose();
  });

  testWidgets('只有一隻貓時，備註列仍自成一個節點，不和標題、貓名合併', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpFeedAcceptanceCard(tester, rows: [defaultRows[0]]);

    // 標籤完全相等，代表沒有併入標題或貓名
    expect(
      tester.getSemantics(findNoteRow(0)),
      isSemantics(label: '編輯小花的備註\n$note', isButton: true, hasTapAction: true)
    );
    // 標題所在的節點不是按鈕，代表備註列的按鈕沒有併到卡片上
    expect(tester.getSemantics(find.text('接受度')), isSemantics(isButton: false, hasTapAction: false));
    handle.dispose();
  });

  testWidgets('以無障礙的點擊動作開啟這隻貓的備註對話框', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpFeedAcceptanceCard(tester);

    tester.semantics.tap(find.semantics.byLabel('編輯小黑的備註\n沒有備註'));
    await tester.pumpAndSettle();

    expect(find.byType(AcceptanceNoteDialog), findsOneWidget);
    expect(noteDialog(tester).catName, equals('小黑'));
    handle.dispose();
  });
}
