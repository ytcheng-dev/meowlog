import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/constants/symptom_type.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/option_chip_group.dart';
import 'package:meowlog/widgets/record_form/symptom_form_fields.dart';

void main() {
  group('widgets/record_form/symptom_form_fields', () {
    testLayout();
    testType();
    testNote();
  });
}

// 記錄 onSymptomTypeSelected 收到的值
class Callbacks {
  final List<SymptomType?> selected = [];
}

// 建立由測試釋放的 controller
TextEditingController createNoteController(String text) {
  final TextEditingController controller = TextEditingController(text: text);
  addTearDown(controller.dispose);
  return controller;
}

// 固定傳入的資料，callback 只記錄，不改變選取的狀態
Future<Callbacks> pumpSymptomFormFields(WidgetTester tester, {SymptomType? symptomType, TextEditingController? noteController}) async {
  final Callbacks callbacks = Callbacks();

  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: SymptomFormFields(
          symptomType: symptomType,
          onSymptomTypeSelected: callbacks.selected.add,
          noteController: noteController ?? createNoteController('')
        )
      )
    )
  );

  return callbacks;
}

// 模擬畫面的行為：收到 onSymptomTypeSelected 時，更新選取的類型再重建
Future<void> pumpInteractiveSymptomFormFields(WidgetTester tester) async {
  final TextEditingController noteController = createNoteController('');
  SymptomType? symptomType;

  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => SymptomFormFields(
            symptomType: symptomType,
            onSymptomTypeSelected: (value) => setState(() => symptomType = value),
            noteController: noteController
          )
        )
      )
    )
  );
}

Finder findTypeLabel() => find.text('類型 *');

Finder findChip(String text) {
  return find.descendant(of: find.byType(OptionChipGroup), matching: find.widgetWithText(ChoiceChip, text));
}

Finder findNoteField() => find.widgetWithText(TextField, '備註');

TextField noteField(WidgetTester tester) => tester.widget<TextField>(findNoteField());

Finder findNoteScrollbar() => find.ancestor(of: findNoteField(), matching: find.byType(Scrollbar));

// 捲軸由 RawScrollbar 裡 CustomPaint 的 foregroundPainter 畫出；回傳以它在測試畫布上作畫的函式
void Function(Canvas) paintNoteScrollbar(WidgetTester tester) {
  final Finder customPaint = find.descendant(
    of: findNoteScrollbar(),
    matching: find.byWidgetPredicate((widget) => widget is CustomPaint && widget.foregroundPainter is ScrollbarPainter)
  );
  final RenderCustomPaint renderObject = tester.renderObject<RenderCustomPaint>(customPaint);
  return (canvas) => renderObject.foregroundPainter!.paint(canvas, renderObject.size);
}

List<String?> chipTexts(WidgetTester tester) {
  return tester
      .widgetList<ChoiceChip>(find.descendant(of: find.byType(OptionChipGroup), matching: find.byType(ChoiceChip)))
      .map((chip) => (chip.label as Text).data)
      .toList();
}

List<String?> selectedChipTexts(WidgetTester tester) {
  return tester
      .widgetList<ChoiceChip>(find.descendant(of: find.byType(OptionChipGroup), matching: find.byType(ChoiceChip)))
      .where((chip) => chip.selected)
      .map((chip) => (chip.label as Text).data)
      .toList();
}

Future<void> tapChip(WidgetTester tester, String text) async {
  await tester.tap(findChip(text));
  await tester.pumpAndSettle();
}

void testLayout() {
  testWidgets('由上到下是「類型 *」、晶片、備註', (tester) async {
    await pumpSymptomFormFields(tester);

    final double labelBottom = tester.getBottomLeft(findTypeLabel()).dy;
    final Rect chipGroup = tester.getRect(find.byType(OptionChipGroup));
    final double noteTop = tester.getTopLeft(findNoteField()).dy;

    expect(labelBottom, lessThanOrEqualTo(chipGroup.top));
    expect(chipGroup.bottom, lessThanOrEqualTo(noteTop));
  });
}

void testType() {
  testWidgets('顯示標籤「類型 *」', (tester) async {
    await pumpSymptomFormFields(tester);

    expect(findTypeLabel(), findsOneWidget);
  });

  testWidgets('晶片依序是「嘔吐」「其他」', (tester) async {
    await pumpSymptomFormFields(tester);

    expect(chipTexts(tester), equals(['嘔吐', '其他']));
  });

  testWidgets('symptomType 是 null 時，沒有晶片被選取', (tester) async {
    await pumpSymptomFormFields(tester, symptomType: null);

    expect(selectedChipTexts(tester), isEmpty);
  });

  testWidgets('symptomType 是 SymptomType.vomiting 時，選取「嘔吐」', (tester) async {
    await pumpSymptomFormFields(tester, symptomType: SymptomType.vomiting);

    expect(selectedChipTexts(tester), equals(['嘔吐']));
  });

  testWidgets('symptomType 是 SymptomType.other 時，選取「其他」', (tester) async {
    await pumpSymptomFormFields(tester, symptomType: SymptomType.other);

    expect(selectedChipTexts(tester), equals(['其他']));
  });

  testWidgets('點未選取的「嘔吐」：onSymptomTypeSelected 收到 SymptomType.vomiting', (tester) async {
    final Callbacks callbacks = await pumpSymptomFormFields(tester, symptomType: null);

    await tapChip(tester, '嘔吐');

    expect(callbacks.selected, equals([SymptomType.vomiting]));
  });

  testWidgets('點未選取的「其他」：onSymptomTypeSelected 收到 SymptomType.other', (tester) async {
    final Callbacks callbacks = await pumpSymptomFormFields(tester, symptomType: SymptomType.vomiting);

    await tapChip(tester, '其他');

    expect(callbacks.selected, equals([SymptomType.other]));
  });

  testWidgets('點已選取的晶片：onSymptomTypeSelected 收到 null', (tester) async {
    final Callbacks callbacks = await pumpSymptomFormFields(tester, symptomType: SymptomType.vomiting);

    await tapChip(tester, '嘔吐');

    expect(callbacks.selected, equals([null]));
  });

  testWidgets('點「嘔吐」→ 選取嘔吐，點「其他」→ 改選其他，再點「其他」→ 沒有選取', (tester) async {
    await pumpInteractiveSymptomFormFields(tester);
    expect(selectedChipTexts(tester), isEmpty);

    await tapChip(tester, '嘔吐');
    expect(selectedChipTexts(tester), equals(['嘔吐']));

    await tapChip(tester, '其他');
    expect(selectedChipTexts(tester), equals(['其他']));

    await tapChip(tester, '其他');
    expect(selectedChipTexts(tester), isEmpty);
  });
}

void testNote() {
  testWidgets('顯示標籤是「備註」的輸入框', (tester) async {
    await pumpSymptomFormFields(tester);

    expect(findNoteField(), findsOneWidget);
  });

  testWidgets('傳入的 controller 已經有文字時，輸入框顯示這段文字', (tester) async {
    await pumpSymptomFormFields(tester, noteController: createNoteController('吐毛球'));

    expect(find.descendant(of: findNoteField(), matching: find.text('吐毛球')), findsOneWidget);
  });

  testWidgets('在輸入框輸入文字後，傳入的 controller 的內容跟著改變', (tester) async {
    final TextEditingController noteController = createNoteController('');
    await pumpSymptomFormFields(tester, noteController: noteController);

    await tester.enterText(findNoteField(), '早上吐了一次\n下午正常');
    await tester.pump();

    expect(noteController.text, equals('早上吐了一次\n下午正常'));
  });

  testWidgets('可以換行：鍵盤是多行，最少 1 行、最多 5 行，不限字數', (tester) async {
    await pumpSymptomFormFields(tester);

    expect(noteField(tester).keyboardType, equals(TextInputType.multiline));
    expect(noteField(tester).minLines, equals(1));
    expect(noteField(tester).maxLines, equals(5));
    expect(noteField(tester).maxLength, isNull);
  });

  testWidgets('備註欄外有持續顯示的捲軸，和輸入框共用同一個 ScrollController', (tester) async {
    await pumpSymptomFormFields(tester);

    final Scrollbar scrollbar = tester.widget<Scrollbar>(findNoteScrollbar());
    expect(scrollbar.thumbVisibility, isTrue);
    expect(scrollbar.controller, isNotNull);
    expect(scrollbar.controller, same(noteField(tester).scrollController));
  });

  testWidgets('內容不超過 5 行時，不畫捲軸', (tester) async {
    await pumpSymptomFormFields(tester, noteController: createNoteController('第一行\n第二行\n第三行\n第四行\n第五行'));
    await tester.pumpAndSettle();

    expect(paintNoteScrollbar(tester), paintsNothing);
  });

  testWidgets('內容超過 5 行時，沒有捲動也畫出捲軸', (tester) async {
    await pumpSymptomFormFields(tester, noteController: createNoteController('第一行\n第二行\n第三行\n第四行\n第五行\n第六行'));
    await tester.pumpAndSettle();

    // 依序畫出軌道、軌道邊線、捲軸的滑塊；Android 的滑塊沒有圓角，是 rect
    expect(paintNoteScrollbar(tester), paints..line()..rect());
  });
}
