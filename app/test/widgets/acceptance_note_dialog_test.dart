import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/acceptance_note_dialog.dart';

void main() {
  group('widgets/acceptance_note_dialog', () {
    testContent();
    testSemantics();
    testScrollbar();
    testResults();
    testOverflow();
  });
}

const String catName = '小花';
const String note = '吃幾口就走開';

// 記錄 showAcceptanceNoteDialog 是否已經回傳，以及回傳的結果
class DialogOutcome {
  bool completed = false;
  String? result;
}

// 放一顆按鈕呼叫 showAcceptanceNoteDialog，點開後回傳記錄結果的物件
Future<DialogOutcome> pumpAcceptanceNoteDialog(WidgetTester tester, {String catName = catName, required String? note}) async {
  final DialogOutcome outcome = DialogOutcome();

  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              outcome.result = await showAcceptanceNoteDialog(context, catName: catName, note: note);
              outcome.completed = true;
            },
            child: const Text('開啟')
          )
        )
      )
    )
  );

  await tester.tap(find.text('開啟'));
  await tester.pumpAndSettle();

  return outcome;
}

Finder findDialogButton(String text) {
  return find.descendant(of: find.byType(AcceptanceNoteDialog), matching: find.widgetWithText(TextButton, text));
}

Finder findTextField() {
  return find.descendant(of: find.byType(AcceptanceNoteDialog), matching: find.byType(TextField));
}

TextField textField(WidgetTester tester) {
  return tester.widget<TextField>(findTextField());
}

Finder findScrollbar() => find.ancestor(of: findTextField(), matching: find.byType(Scrollbar));

// 捲軸由 RawScrollbar 裡 CustomPaint 的 foregroundPainter 畫出；回傳以它在測試畫布上作畫的函式
void Function(Canvas) paintScrollbar(WidgetTester tester) {
  final Finder customPaint = find.descendant(
    of: findScrollbar(),
    matching: find.byWidgetPredicate((widget) => widget is CustomPaint && widget.foregroundPainter is ScrollbarPainter)
  );
  final RenderCustomPaint renderObject = tester.renderObject<RenderCustomPaint>(customPaint);
  return (canvas) => renderObject.foregroundPainter!.paint(canvas, renderObject.size);
}

Future<void> tapDialogButton(WidgetTester tester, String text) async {
  await tester.tap(findDialogButton(text));
  await tester.pumpAndSettle();
}

void testContent() {
  testWidgets('標題是「<貓名>的備註」', (tester) async {
    await pumpAcceptanceNoteDialog(tester, note: note);

    expect(find.descendant(of: find.byType(AcceptanceNoteDialog), matching: find.text('$catName的備註')), findsOneWidget);
  });

  testWidgets('有備註時，輸入框帶入備註', (tester) async {
    await pumpAcceptanceNoteDialog(tester, note: note);

    expect(textField(tester).controller!.text, equals(note));
  });

  testWidgets('備註是 null 時，輸入框是空的', (tester) async {
    await pumpAcceptanceNoteDialog(tester, note: null);

    expect(textField(tester).controller!.text, isEmpty);
  });

  testWidgets('顯示「取消」「確定」', (tester) async {
    await pumpAcceptanceNoteDialog(tester, note: note);

    expect(findDialogButton('取消'), findsOneWidget);
    expect(findDialogButton('確定'), findsOneWidget);
  });

  testWidgets('開啟時輸入框取得焦點，游標在文字最後', (tester) async {
    await pumpAcceptanceNoteDialog(tester, note: note);

    expect(tester.widget<EditableText>(find.descendant(of: findTextField(), matching: find.byType(EditableText))).focusNode.hasFocus, isTrue);
    expect(textField(tester).controller!.selection, equals(const TextSelection.collapsed(offset: note.length)));
  });

  testWidgets('輸入框最少 1 行、最多 5 行，不限字數', (tester) async {
    await pumpAcceptanceNoteDialog(tester, note: note);

    expect(textField(tester).minLines, equals(1));
    expect(textField(tester).maxLines, equals(5));
    expect(textField(tester).maxLength, isNull);
  });
}

void testSemantics() {
  testWidgets('輸入框自己的無障礙節點是輸入框，標籤是「<貓名>的備註」', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpAcceptanceNoteDialog(tester, note: note);

    // 同一個節點同時是輸入框、有標籤、有值；標籤沒有被併到標題那一層
    expect(
      tester.getSemantics(findTextField()),
      isSemantics(isTextField: true, label: '$catName的備註', value: note, isFocused: true)
    );
    handle.dispose();
  });
}

void testScrollbar() {
  testWidgets('輸入框外有持續顯示的捲軸，和輸入框共用同一個 ScrollController', (tester) async {
    await pumpAcceptanceNoteDialog(tester, note: note);

    final Scrollbar scrollbar = tester.widget<Scrollbar>(findScrollbar());
    expect(scrollbar.thumbVisibility, isTrue);
    expect(scrollbar.controller, isNotNull);
    expect(scrollbar.controller, same(textField(tester).scrollController));
  });

  testWidgets('內容不超過 5 行時，不畫捲軸', (tester) async {
    await pumpAcceptanceNoteDialog(tester, note: note);

    expect(paintScrollbar(tester), paintsNothing);
  });

  testWidgets('內容超過 5 行時，沒有捲動也畫出捲軸', (tester) async {
    await pumpAcceptanceNoteDialog(tester, note: '第一行\n第二行\n第三行\n第四行\n第五行\n第六行\n第七行');

    // 依序畫出軌道、軌道邊線、捲軸的滑塊；Android 的滑塊沒有圓角，是 rect
    expect(paintScrollbar(tester), paints..line()..rect());
  });
}

void testResults() {
  testWidgets('修改內容後按「確定」，回傳輸入的內容並關閉', (tester) async {
    final DialogOutcome outcome = await pumpAcceptanceNoteDialog(tester, note: note);

    await tester.enterText(findTextField(), '新的備註');
    await tester.pump();

    // 輸入不會關閉對話框，也還沒有回傳
    expect(find.byType(AcceptanceNoteDialog), findsOneWidget);
    expect(outcome.completed, isFalse);

    await tapDialogButton(tester, '確定');

    expect(find.byType(AcceptanceNoteDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, equals('新的備註'));
  });

  testWidgets('沒有修改直接按「確定」，回傳原本的備註', (tester) async {
    final DialogOutcome outcome = await pumpAcceptanceNoteDialog(tester, note: note);

    await tapDialogButton(tester, '確定');

    expect(find.byType(AcceptanceNoteDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, equals(note));
  });

  testWidgets('備註是 null、沒有輸入就按「確定」，回傳空字串', (tester) async {
    final DialogOutcome outcome = await pumpAcceptanceNoteDialog(tester, note: null);

    await tapDialogButton(tester, '確定');

    expect(outcome.completed, isTrue);
    expect(outcome.result, equals(''));
  });

  testWidgets('前後有空白、內容換行時，按「確定」回傳原樣', (tester) async {
    final DialogOutcome outcome = await pumpAcceptanceNoteDialog(tester, note: note);

    await tester.enterText(findTextField(), '  第一行\n第二行  ');
    await tester.pump();
    await tapDialogButton(tester, '確定');

    expect(outcome.completed, isTrue);
    expect(outcome.result, equals('  第一行\n第二行  '));
  });

  testWidgets('送出換行的動作，不會關閉對話框，也不會回傳', (tester) async {
    final DialogOutcome outcome = await pumpAcceptanceNoteDialog(tester, note: note);

    await tester.testTextInput.receiveAction(TextInputAction.newline);
    await tester.pumpAndSettle();

    expect(find.byType(AcceptanceNoteDialog), findsOneWidget);
    expect(outcome.completed, isFalse);
  });

  testWidgets('修改內容後按「取消」，回傳 null 並關閉', (tester) async {
    final DialogOutcome outcome = await pumpAcceptanceNoteDialog(tester, note: note);

    await tester.enterText(findTextField(), '新的備註');
    await tester.pump();
    expect(outcome.completed, isFalse);

    await tapDialogButton(tester, '取消');

    expect(find.byType(AcceptanceNoteDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, isNull);
  });

  testWidgets('點對話框外面，回傳 null 並關閉', (tester) async {
    final DialogOutcome outcome = await pumpAcceptanceNoteDialog(tester, note: note);

    await tester.enterText(findTextField(), '新的備註');
    await tester.pump();

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.byType(AcceptanceNoteDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, isNull);
  });

  testWidgets('按返回鍵，回傳 null 並關閉', (tester) async {
    final DialogOutcome outcome = await pumpAcceptanceNoteDialog(tester, note: note);

    await tester.enterText(findTextField(), '新的備註');
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(AcceptanceNoteDialog), findsNothing);
    expect(outcome.completed, isTrue);
    expect(outcome.result, isNull);
  });
}

void testOverflow() {
  // 手機直向寬 360dp；貓名很長（標題會換成好幾行），內容超過 5 行，輸入框會撐到 5 行
  const double keyboardHeight = 300;
  const String longCatName = '名字很長很長很長很長很長很長很長很長的貓';
  const String longNote = '第一行\n第二行\n第三行\n第四行\n第五行\n第六行\n第七行';

  for (final double scale in [1.3, 1.5]) {
    testWidgets('鍵盤跳出、字型放大 $scale 倍、貓名很長、內容超過 5 行時，輸入框維持 5 行的高度，標題與輸入框一起捲動，按鈕在鍵盤上方', (tester) async {
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      // 先在高度足夠的畫面開啟，量出 5 行的輸入框高度
      tester.view.physicalSize = const Size(1080, 2000 * 3);
      await pumpAcceptanceNoteDialog(tester, catName: longCatName, note: longNote);
      final double fiveLinesHeight = tester.getSize(findTextField()).height;

      // 改成 360×640dp、鍵盤跳出，對話框重新排版
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.viewInsets = const FakeViewPadding(bottom: keyboardHeight * 3);
      await tester.pumpAndSettle();

      expect(MediaQuery.textScalerOf(tester.element(find.byType(AcceptanceNoteDialog))).scale(10), moreOrLessEquals(10 * scale));
      expect(tester.takeException(), isNull);

      // 高度不夠時輸入框不被壓縮
      expect(tester.getSize(findTextField()).height, moreOrLessEquals(fiveLinesHeight));

      // 按鈕固定在下方，在鍵盤上方
      expect(tester.getBottomLeft(findDialogButton('取消')).dy, lessThanOrEqualTo(640 - keyboardHeight));
      expect(tester.getBottomLeft(findDialogButton('確定')).dy, lessThanOrEqualTo(640 - keyboardHeight));

      // 標題與輸入框在同一個捲動區域裡
      final Finder title = find.descendant(of: find.byType(AcceptanceNoteDialog), matching: find.text('$longCatName的備註'));
      final Finder titleScrollView = find.ancestor(of: title, matching: find.byType(SingleChildScrollView));
      expect(titleScrollView, findsOneWidget);
      expect(find.ancestor(of: findTextField(), matching: titleScrollView), findsOneWidget);

      // 內容確實超出可見的高度，可以捲動。不實際拖曳，因為鍵盤跳出時會自動捲到游標（第 7 行最後），外層可能已經捲到底
      // 標題不在輸入框裡，往上最近的 Scrollable 就是這個 SingleChildScrollView 的，不會找到輸入框內部的
      final ScrollableState scrollable = tester.state<ScrollableState>(find.ancestor(of: title, matching: find.byType(Scrollable)).first);
      expect(scrollable.position.maxScrollExtent, greaterThan(0));
    });
  }

  testWidgets('高度不夠時有兩層捲動：在輸入框上拖曳只捲動輸入框，外層捲動不影響輸入框，捲軸跟著輸入框', (tester) async {
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    // 360×640dp、鍵盤跳出
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboardHeight * 3);
    await pumpAcceptanceNoteDialog(tester, catName: longCatName, note: longNote);

    final Finder title = find.descendant(of: find.byType(AcceptanceNoteDialog), matching: find.text('$longCatName的備註'));
    final ScrollPosition outer = tester.state<ScrollableState>(find.ancestor(of: title, matching: find.byType(Scrollable)).first).position;
    final ScrollPosition inner = tester.widget<Scrollbar>(findScrollbar()).controller!.position;

    // 兩層都可以捲動，捲軸跟著的是輸入框，不是外層
    expect(outer.maxScrollExtent, greaterThan(0));
    expect(inner.maxScrollExtent, greaterThan(0));
    expect(inner, isNot(same(outer)));

    // 外層捲到底；游標在第 7 行最後，輸入框也在最下面
    outer.jumpTo(outer.maxScrollExtent);
    await tester.pumpAndSettle();
    final double innerBefore = inner.pixels;
    expect(innerBefore, greaterThan(0));

    // 在輸入框上往下拖：輸入框往上捲，外層不動
    await tester.drag(findTextField(), const Offset(0, 40));
    await tester.pumpAndSettle();
    expect(inner.pixels, lessThan(innerBefore));
    expect(outer.pixels, equals(outer.maxScrollExtent));

    // 外層捲回頂端：輸入框的捲動位置不變，捲軸仍然畫出來
    final double innerAfterDrag = inner.pixels;
    outer.jumpTo(0);
    await tester.pumpAndSettle();
    expect(inner.pixels, equals(innerAfterDrag));
    expect(paintScrollbar(tester), paints..line()..rect());
  });
}
