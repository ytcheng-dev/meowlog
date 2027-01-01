import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/option_chip_group.dart';

const List<String> acceptanceOptions = ['超級不愛', '不愛', '普通', '喜歡'];
const List<String> granuleOptions = ['大', '中', '小'];

void main() {
  group('widgets/option_chip_group', () {
    testOptions();
    testSelection();
    testInteraction();
    testDisabled();
    testSemantics();
    testSize();
  });
}

// width 有值時，元件放在這個寬度的範圍內，靠左上
Future<void> pumpOptionChipGroup(
  WidgetTester tester, {
  List<String> options = acceptanceOptions,
  String? selected,
  ValueChanged<String?>? onSelected,
  double? width
}) async {
  final Widget group = OptionChipGroup(options: options, selected: selected, onSelected: onSelected);

  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: width == null
            ? group
            : Align(alignment: Alignment.topLeft, child: SizedBox(width: width, child: group))
      )
    )
  );
}

// 由測試扮演使用的一方：收到 onSelected 就更新 selected
Future<void> pumpControlledOptionChipGroup(WidgetTester tester, {List<String> options = acceptanceOptions, String? initialSelected}) async {
  String? selected = initialSelected;

  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => OptionChipGroup(
            options: options,
            selected: selected,
            onSelected: (value) => setState(() => selected = value)
          )
        )
      )
    )
  );
}

Finder findChip(String text) => find.widgetWithText(ChoiceChip, text);

// 看得到的晶片：ChoiceChip 底下第一個 Material，不含撐到 48dp 的可點擊區域
Finder findVisibleChip(String text) => find.descendant(of: findChip(text), matching: find.byType(Material)).first;

List<String?> chipTexts(WidgetTester tester) {
  return tester.widgetList<ChoiceChip>(find.byType(ChoiceChip)).map((chip) => (chip.label as Text).data).toList();
}

List<String?> selectedChipTexts(WidgetTester tester) {
  return tester
      .widgetList<ChoiceChip>(find.byType(ChoiceChip))
      .where((chip) => chip.selected)
      .map((chip) => (chip.label as Text).data)
      .toList();
}

void testOptions() {
  testWidgets('依傳入的順序顯示每個晶片', (tester) async {
    await pumpOptionChipGroup(tester, onSelected: (_) {});

    expect(chipTexts(tester), equals(acceptanceOptions));
  });

  testWidgets('傳入其他選項時，依傳入的順序顯示', (tester) async {
    await pumpOptionChipGroup(tester, options: granuleOptions, onSelected: (_) {});

    expect(chipTexts(tester), equals(granuleOptions));
  });

  testWidgets('沒有選項也沒有傳入值時，不顯示任何晶片', (tester) async {
    await pumpOptionChipGroup(tester, options: const [], onSelected: (_) {});

    expect(find.byType(ChoiceChip), findsNothing);
  });
}

void testSelection() {
  testWidgets('selected 是 null 時，全部都未選取', (tester) async {
    await pumpOptionChipGroup(tester, onSelected: (_) {});

    expect(selectedChipTexts(tester), isEmpty);
  });

  testWidgets('只有符合 selected 的晶片是選取的', (tester) async {
    await pumpOptionChipGroup(tester, selected: '普通', onSelected: (_) {});

    expect(selectedChipTexts(tester), equals(['普通']));
  });

  testWidgets('傳入的值不在選項裡時，最後多一個晶片放這段文字，而且是選取的', (tester) async {
    await pumpOptionChipGroup(tester, selected: '舊選項', onSelected: (_) {});

    expect(chipTexts(tester), equals([...acceptanceOptions, '舊選項']));
    expect(selectedChipTexts(tester), equals(['舊選項']));
  });

  testWidgets('傳入的值在選項裡時，不會多出晶片', (tester) async {
    await pumpOptionChipGroup(tester, selected: '喜歡', onSelected: (_) {});

    expect(chipTexts(tester), equals(acceptanceOptions));
  });
}

void testInteraction() {
  testWidgets('點未選取的晶片，onSelected 收到這段文字', (tester) async {
    final List<String?> received = [];
    await pumpOptionChipGroup(tester, selected: '普通', onSelected: received.add);

    await tester.tap(findChip('喜歡'));
    await tester.pump();

    expect(received, equals(['喜歡']));
  });

  testWidgets('點已選取的晶片，onSelected 收到 null', (tester) async {
    final List<String?> received = [];
    await pumpOptionChipGroup(tester, selected: '普通', onSelected: received.add);

    await tester.tap(findChip('普通'));
    await tester.pump();

    expect(received, equals([null]));
  });

  testWidgets('點多出的那個晶片，onSelected 收到 null', (tester) async {
    final List<String?> received = [];
    await pumpOptionChipGroup(tester, selected: '舊選項', onSelected: received.add);

    await tester.tap(findChip('舊選項'));
    await tester.pump();

    expect(received, equals([null]));
  });

  testWidgets('使用的一方沒有更新 selected 時，選取的晶片不會變', (tester) async {
    final List<String?> received = [];
    await pumpOptionChipGroup(tester, onSelected: received.add);

    await tester.tap(findChip('普通'));
    await tester.pump();

    expect(received, equals(['普通']));
    expect(selectedChipTexts(tester), isEmpty);
  });

  testWidgets('值改成另一個選項後，多出的晶片消失', (tester) async {
    await pumpControlledOptionChipGroup(tester, initialSelected: '舊選項');

    expect(chipTexts(tester), equals([...acceptanceOptions, '舊選項']));
    expect(selectedChipTexts(tester), equals(['舊選項']));

    await tester.tap(findChip('喜歡'));
    await tester.pump();

    expect(chipTexts(tester), equals(acceptanceOptions));
    expect(selectedChipTexts(tester), equals(['喜歡']));
  });

  testWidgets('點多出的晶片取消選取後，它就消失', (tester) async {
    await pumpControlledOptionChipGroup(tester, initialSelected: '舊選項');

    expect(chipTexts(tester), equals([...acceptanceOptions, '舊選項']));
    expect(selectedChipTexts(tester), equals(['舊選項']));

    await tester.tap(findChip('舊選項'));
    await tester.pump();

    expect(chipTexts(tester), equals(acceptanceOptions));
    expect(selectedChipTexts(tester), isEmpty);
  });

  testWidgets('依序選取、改選、取消選取', (tester) async {
    await pumpControlledOptionChipGroup(tester);

    expect(selectedChipTexts(tester), isEmpty);

    await tester.tap(findChip('不愛'));
    await tester.pump();
    expect(selectedChipTexts(tester), equals(['不愛']));

    await tester.tap(findChip('喜歡'));
    await tester.pump();
    expect(selectedChipTexts(tester), equals(['喜歡']));

    await tester.tap(findChip('喜歡'));
    await tester.pump();
    expect(selectedChipTexts(tester), isEmpty);
  });
}

void testDisabled() {
  testWidgets('停用時，晶片不能點', (tester) async {
    await pumpOptionChipGroup(tester, selected: '普通');

    for (final ChoiceChip chip in tester.widgetList<ChoiceChip>(find.byType(ChoiceChip))) {
      expect(chip.isEnabled, isFalse);
    }

    await tester.tap(findChip('喜歡'));
    await tester.pump();

    expect(selectedChipTexts(tester), equals(['普通']));
  });

  testWidgets('停用時，仍然顯示選取的是哪一個', (tester) async {
    await pumpOptionChipGroup(tester, selected: '普通');

    expect(selectedChipTexts(tester), equals(['普通']));
  });

  testWidgets('停用時，傳入的值不在選項裡，仍然顯示多出的晶片並呈現選取', (tester) async {
    await pumpOptionChipGroup(tester, selected: '舊選項');

    expect(chipTexts(tester), equals([...acceptanceOptions, '舊選項']));
    expect(selectedChipTexts(tester), equals(['舊選項']));
  });

  testWidgets('停用時，無障礙標示說明已停用', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpOptionChipGroup(tester, selected: '普通');

    expect(tester.getSemantics(findChip('普通')), isSemantics(hasEnabledState: true, isEnabled: false));
    expect(tester.getSemantics(findChip('喜歡')), isSemantics(hasEnabledState: true, isEnabled: false));
    handle.dispose();
  });
}

void testSemantics() {
  testWidgets('每個晶片標為單選項目，並說明是否已選取', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpControlledOptionChipGroup(tester);

    expect(tester.getSemantics(findChip('普通')), isSemantics(isInMutuallyExclusiveGroup: true, hasCheckedState: true, isChecked: false));
    expect(tester.getSemantics(findChip('喜歡')), isSemantics(isInMutuallyExclusiveGroup: true, hasCheckedState: true, isChecked: false));

    await tester.tap(findChip('普通'));
    await tester.pump();

    expect(tester.getSemantics(findChip('普通')), isSemantics(isInMutuallyExclusiveGroup: true, hasCheckedState: true, isChecked: true));
    expect(tester.getSemantics(findChip('喜歡')), isSemantics(isInMutuallyExclusiveGroup: true, hasCheckedState: true, isChecked: false));
    handle.dispose();
  });

  testWidgets('可操作時，無障礙標示為已啟用', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpOptionChipGroup(tester, onSelected: (_) {});

    expect(tester.getSemantics(findChip('普通')), isSemantics(hasEnabledState: true, isEnabled: true));
    handle.dispose();
  });

  testWidgets('可點擊區域至少 48×48dp（包括只有一個字的選項）', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpOptionChipGroup(tester, options: granuleOptions, selected: '中', onSelected: (_) {});

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

    await pumpOptionChipGroup(tester, selected: '超級不愛', onSelected: (_) {});

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });
}

void testSize() {
  testWidgets('預設字型下，未選取的晶片外觀高度約 36dp', (tester) async {
    await pumpOptionChipGroup(tester, onSelected: (_) {});

    expect(tester.getSize(findVisibleChip('普通')).height, moreOrLessEquals(36));
  });

  testWidgets('預設字型下，選取的晶片外觀高度約 36dp', (tester) async {
    await pumpOptionChipGroup(tester, selected: '普通', onSelected: (_) {});

    expect(tester.getSize(findVisibleChip('普通')).height, moreOrLessEquals(36));
  });

  testWidgets('選取前後晶片的尺寸不變', (tester) async {
    await pumpControlledOptionChipGroup(tester);
    final Size unselected = tester.getSize(findVisibleChip('超級不愛'));

    await tester.tap(findChip('超級不愛'));
    await tester.pumpAndSettle();
    expect(selectedChipTexts(tester), equals(['超級不愛']));

    expect(tester.getSize(findVisibleChip('超級不愛')), equals(unselected));
  });

  testWidgets('4 個接受度選項在寬 296dp 的範圍內排成一行：全部未選取', (tester) async {
    await pumpOptionChipGroup(tester, onSelected: (_) {}, width: 296);

    expectSingleRow(tester, acceptanceOptions);
  });

  testWidgets('4 個接受度選項在寬 296dp 的範圍內排成一行：選取「超級不愛」', (tester) async {
    await pumpOptionChipGroup(tester, selected: '超級不愛', onSelected: (_) {}, width: 296);

    expectSingleRow(tester, acceptanceOptions);
  });
}

// 每個晶片的上緣位置相同，就是排在同一行
void expectSingleRow(WidgetTester tester, List<String> options) {
  final double firstTop = tester.getRect(findVisibleChip(options.first)).top;

  for (final String option in options) {
    expect(tester.getRect(findVisibleChip(option)).top, moreOrLessEquals(firstTop), reason: '「$option」換到下一行');
  }
}
