import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/record_form/weight_form_fields.dart';

void main() {
  group('widgets/record_form/weight_form_fields', () {
    testField();
    testInput();
  });
}

// 建立由測試釋放的 controller 與 focusNode
TextEditingController createWeightController(String text) {
  final TextEditingController controller = TextEditingController(text: text);
  addTearDown(controller.dispose);
  return controller;
}

FocusNode createWeightFocusNode() {
  final FocusNode focusNode = FocusNode();
  addTearDown(focusNode.dispose);
  return focusNode;
}

Future<void> pumpWeightFormFields(WidgetTester tester, {TextEditingController? weightController, FocusNode? weightFocusNode}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: WeightFormFields(
          weightController: weightController ?? createWeightController(''),
          weightFocusNode: weightFocusNode
        )
      )
    )
  );
}

Finder findWeightField() => find.widgetWithText(TextField, '重量 *');

TextField weightField(WidgetTester tester) => tester.widget<TextField>(findWeightField());

bool hasFocus(WidgetTester tester) {
  return tester.widget<EditableText>(find.descendant(of: findWeightField(), matching: find.byType(EditableText))).focusNode.hasFocus;
}

void testField() {
  testWidgets('顯示標籤是「重量 *」的輸入框', (tester) async {
    await pumpWeightFormFields(tester);

    expect(findWeightField(), findsOneWidget);
  });

  testWidgets('欄位是空的、沒有焦點時，也顯示單位「公斤」', (tester) async {
    await pumpWeightFormFields(tester);
    await tester.pumpAndSettle();

    expect(hasFocus(tester), isFalse);
    final Finder unit = find.descendant(of: findWeightField(), matching: find.text('公斤'));
    expect(unit, findsOneWidget);
    // 單位外層的 AnimatedOpacity 在標籤沒有浮起時是 0，看不見
    expect(tester.widget<AnimatedOpacity>(find.ancestor(of: unit, matching: find.byType(AnimatedOpacity)).first).opacity, equals(1.0));
  });

  testWidgets('傳入的 controller 已經有文字時，輸入框顯示這段文字', (tester) async {
    await pumpWeightFormFields(tester, weightController: createWeightController('4.25'));

    expect(find.descendant(of: findWeightField(), matching: find.text('4.25')), findsOneWidget);
  });

  testWidgets('數字鍵盤，有小數點、沒有正負號；單行', (tester) async {
    await pumpWeightFormFields(tester);

    expect(weightField(tester).keyboardType, equals(const TextInputType.numberWithOptions(decimal: true, signed: false)));
    expect(weightField(tester).maxLines, equals(1));
  });

  testWidgets('開啟時沒有焦點', (tester) async {
    await pumpWeightFormFields(tester, weightFocusNode: createWeightFocusNode());
    await tester.pumpAndSettle();

    expect(hasFocus(tester), isFalse);
  });

  testWidgets('呼叫傳入的 focusNode 的 requestFocus()，輸入框取得焦點', (tester) async {
    final FocusNode weightFocusNode = createWeightFocusNode();
    await pumpWeightFormFields(tester, weightFocusNode: weightFocusNode);
    expect(hasFocus(tester), isFalse);

    weightFocusNode.requestFocus();
    await tester.pump();

    expect(hasFocus(tester), isTrue);
  });
}

void testInput() {
  for (final String text in ['4.25', '12', '123', '.5', '5.', '05']) {
    testWidgets('可以輸入「$text」，controller 跟著改變', (tester) async {
      final TextEditingController weightController = createWeightController('');
      await pumpWeightFormFields(tester, weightController: weightController);

      await tester.enterText(findWeightField(), text);
      await tester.pump();

      expect(weightController.text, equals(text));
    });
  }

  for (final (String text, String reason) in [
    ('4.255', '三位小數'),
    ('4.2.5', '兩個小數點'),
    ('-4', '負號'),
    ('4a', '英文字母'),
    ('4,25', '逗號')
  ]) {
    testWidgets('不能輸入「$text」（$reason），controller 維持原本的內容', (tester) async {
      final TextEditingController weightController = createWeightController('4.2');
      await pumpWeightFormFields(tester, weightController: weightController);

      await tester.enterText(findWeightField(), text);
      await tester.pump();

      expect(weightController.text, equals('4.2'));
    });
  }

  testWidgets('依序輸入「4」→「4.」→「4.2」→「4.25」都接受，再輸入「4.255」維持「4.25」', (tester) async {
    final TextEditingController weightController = createWeightController('');
    await pumpWeightFormFields(tester, weightController: weightController);

    for (final String text in ['4', '4.', '4.2', '4.25']) {
      await tester.enterText(findWeightField(), text);
      await tester.pump();
      expect(weightController.text, equals(text));
    }

    await tester.enterText(findWeightField(), '4.255');
    await tester.pump();
    expect(weightController.text, equals('4.25'));
  });
}
