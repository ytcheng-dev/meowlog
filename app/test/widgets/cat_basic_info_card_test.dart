import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/constants/form_mode.dart';
import 'package:meowlog/models/cat.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/cat_avatar.dart';
import 'package:meowlog/widgets/cat_basic_info_card.dart';
import 'package:meowlog/widgets/date_dialog.dart';

void main() {
  group('widgets/cat_basic_info_card', () {
    testHeader();
    testContent();
    testCallbacks();
    testDatePicker();
    testUpdate();
    testLayout();
  });
}

Future<void> pumpCatBasicInfoCard(
  WidgetTester tester, {
  Cat? cat,
  FormMode mode = FormMode.view,
  VoidCallback? onEdit,
  void Function(String name, DateTime? birthDate)? onSave,
  VoidCallback? onCancel,
  bool isSaving = false,
  FocusNode? nameFocusNode
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: CatBasicInfoCard(
          cat: cat,
          mode: mode,
          onEdit: onEdit,
          onSave: onSave,
          onCancel: onCancel,
          isSaving: isSaving,
          nameFocusNode: nameFocusNode
        )
      )
    )
  );
}

// 以 StatefulBuilder 模擬父層重新 build，State 會沿用，只觸發 didUpdateWidget
class CardParent {
  CardParent(this.cat, this.mode);

  Cat? cat;
  FormMode mode;
  late StateSetter _setState;

  Future<void> pump(WidgetTester tester, {void Function(String name, DateTime? birthDate)? onSave, VoidCallback? onCancel}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              _setState = setState;
              return CatBasicInfoCard(cat: cat, mode: mode, onSave: onSave, onCancel: onCancel);
            }
          )
        )
      )
    );
  }

  // 只更新有傳入的參數
  Future<void> update(WidgetTester tester, {Cat? cat, FormMode? mode}) async {
    _setState(() {
      if (cat != null) this.cat = cat;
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
  return find.descendant(of: find.byType(CatBasicInfoCard), matching: find.widgetWithIcon(IconButton, icon));
}

IconButton iconButton(WidgetTester tester, IconData icon) {
  return tester.widget<IconButton>(findIconButton(icon));
}

Future<void> openDateDialog(WidgetTester tester) async {
  await tester.tap(findField('生日／領養日'));
  await tester.pumpAndSettle();
}

Future<void> tapDialogButton(WidgetTester tester, String text) async {
  await tester.tap(find.descendant(of: find.byType(DateDialog), matching: find.widgetWithText(TextButton, text)));
  await tester.pumpAndSettle();
}

// 在已開啟的日期對話框點目前月份的某一天，再按「確定」
Future<void> pickDay(WidgetTester tester, String day) async {
  await tester.tap(find.descendant(of: find.byType(CalendarDatePicker), matching: find.text(day)));
  await tester.pumpAndSettle();
  await tapDialogButton(tester, '確定');
}

void testHeader() {
  testWidgets('顯示「基本資料」', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false));

    expect(
      find.descendant(of: find.byType(CatBasicInfoCard), matching: find.text('基本資料')),
      findsOneWidget
    );
  });

  testWidgets('檢視模式只有 edit 按鈕，tooltip 為「編輯」', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false));

    expect(findIconButton(Icons.edit), findsOneWidget);
    expect(iconButton(tester, Icons.edit).tooltip, equals('編輯'));
    expect(findIconButton(Icons.close), findsNothing);
    expect(findIconButton(Icons.check), findsNothing);
  });

  testWidgets('編輯模式有 close（tooltip「取消」）與 check（tooltip「儲存」），check 在右邊', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false), mode: FormMode.edit);

    expect(findIconButton(Icons.edit), findsNothing);
    expect(findIconButton(Icons.close), findsOneWidget);
    expect(iconButton(tester, Icons.close).tooltip, equals('取消'));
    expect(findIconButton(Icons.check), findsOneWidget);
    expect(iconButton(tester, Icons.check).tooltip, equals('儲存'));
    expect(tester.getCenter(findIconButton(Icons.check)).dx, greaterThan(tester.getCenter(findIconButton(Icons.close)).dx));
  });

  testWidgets('新增模式只有 check 按鈕，tooltip 為「儲存」', (tester) async {
    await pumpCatBasicInfoCard(tester, mode: FormMode.create);

    expect(findIconButton(Icons.edit), findsNothing);
    expect(findIconButton(Icons.close), findsNothing);
    expect(findIconButton(Icons.check), findsOneWidget);
    expect(iconButton(tester, Icons.check).tooltip, equals('儲存'));
  });
}

void testContent() {
  testWidgets('顯示頭像', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false));

    expect(find.byType(CatAvatar), findsOneWidget);
  });

  testWidgets('「名字」欄位顯示貓名，標籤不加星號', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false));

    expect(findField('名字'), findsOneWidget);
    expect(fieldText(tester, '名字'), equals('貓A'));
  });

  testWidgets('長名字換行，欄位高度隨行數增加，鍵盤維持單行', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '很長的貓名' * 10, isArchived: false));

    expect(field(tester, '名字').maxLines, isNull);
    expect(field(tester, '名字').keyboardType, equals(TextInputType.text));
    expect(tester.getSize(findField('名字')).height, greaterThan(tester.getSize(findField('生日／領養日')).height));
  });

  testWidgets('有生日時，「生日／領養日」顯示 yyyy/MM/dd，月和日補零', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)));

    expect(findField('生日／領養日'), findsOneWidget);
    expect(fieldText(tester, '生日／領養日'), equals('2021/05/03'));
  });

  testWidgets('月和日是兩位數時，不另外補零', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 12, 25)));

    expect(fieldText(tester, '生日／領養日'), equals('2021/12/25'));
  });

  testWidgets('沒有生日時，「生日／領養日」顯示「—」', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false));

    expect(fieldText(tester, '生日／領養日'), equals('—'));
  });

  testWidgets('檢視模式的欄位都是唯讀，而且拿不到焦點', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false));

    expect(field(tester, '名字').readOnly, isTrue);
    expect(field(tester, '名字').canRequestFocus, isFalse);
    expect(field(tester, '生日／領養日').readOnly, isTrue);
    expect(field(tester, '生日／領養日').canRequestFocus, isFalse);
  });

  testWidgets('檢視模式的欄位不畫外框，日期欄位沒有圖示', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)));

    final Matcher noLine = isA<OutlineInputBorder>().having((border) => border.borderSide.style, 'borderSide.style', BorderStyle.none);
    expect(field(tester, '名字').decoration!.enabledBorder, noLine);
    expect(field(tester, '生日／領養日').decoration!.enabledBorder, noLine);
    expect(field(tester, '生日／領養日').decoration!.suffixIcon, isNull);
  });

  testWidgets('編輯模式：名字標籤加「 *」、可以輸入；日期欄位唯讀、拿不到焦點', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)), mode: FormMode.edit);

    expect(findField('名字'), findsNothing);
    expect(findField('名字 *'), findsOneWidget);
    expect(field(tester, '名字 *').readOnly, isFalse);
    expect(field(tester, '名字 *').canRequestFocus, isTrue);
    expect(findField('生日／領養日'), findsOneWidget);
    expect(field(tester, '生日／領養日').readOnly, isTrue);
    expect(field(tester, '生日／領養日').canRequestFocus, isFalse);
  });

  testWidgets('編輯模式：欄位使用主題的外框，日期欄位沒有圖示', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)), mode: FormMode.edit);

    expect(field(tester, '名字 *').decoration!.border, isNull);
    expect(field(tester, '名字 *').decoration!.enabledBorder, isNull);
    expect(field(tester, '生日／領養日').decoration!.border, isNull);
    expect(field(tester, '生日／領養日').decoration!.enabledBorder, isNull);
    expect(field(tester, '生日／領養日').decoration!.suffixIcon, isNull);
  });

  testWidgets('編輯模式：欄位顯示目前的資料，有日期時為 yyyy/MM/dd', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)), mode: FormMode.edit);

    expect(fieldText(tester, '名字 *'), equals('貓A'));
    expect(fieldText(tester, '生日／領養日'), equals('2021/05/03'));
  });

  testWidgets('編輯模式：沒有日期時，日期欄位是空的', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false), mode: FormMode.edit);

    expect(fieldText(tester, '生日／領養日'), isEmpty);
  });

  testWidgets('新增模式：欄位是空的，標籤與外框同編輯模式，日期欄位沒有圖示', (tester) async {
    await pumpCatBasicInfoCard(tester, mode: FormMode.create);

    expect(fieldText(tester, '名字 *'), isEmpty);
    expect(fieldText(tester, '生日／領養日'), isEmpty);
    expect(field(tester, '名字 *').readOnly, isFalse);
    expect(field(tester, '名字 *').decoration!.border, isNull);
    expect(field(tester, '名字 *').decoration!.enabledBorder, isNull);
    expect(field(tester, '生日／領養日').decoration!.border, isNull);
    expect(field(tester, '生日／領養日').decoration!.enabledBorder, isNull);
    expect(field(tester, '生日／領養日').decoration!.suffixIcon, isNull);
  });

  testWidgets('nameFocusNode 原樣傳給名字欄位', (tester) async {
    final FocusNode focusNode = FocusNode();
    addTearDown(focusNode.dispose);

    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false), mode: FormMode.edit, nameFocusNode: focusNode);

    expect(field(tester, '名字 *').focusNode, same(focusNode));
  });
}

void testCallbacks() {
  testWidgets('按 edit 會呼叫 onEdit', (tester) async {
    int editCount = 0;
    await pumpCatBasicInfoCard(
      tester,
      cat: Cat(catID: 1, name: '貓A', isArchived: false),
      onEdit: () => editCount++
    );

    await tester.tap(find.byTooltip('編輯'));
    await tester.pump();

    expect(editCount, equals(1));
  });

  testWidgets('編輯模式按 check，onSave 收到名字的原始文字與目前的日期', (tester) async {
    int saveCount = 0;
    String? savedName;
    DateTime? savedBirthDate;
    await pumpCatBasicInfoCard(
      tester,
      cat: Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)),
      mode: FormMode.edit,
      onSave: (name, birthDate) {
        saveCount++;
        savedName = name;
        savedBirthDate = birthDate;
      }
    );

    await tester.enterText(findField('名字 *'), '  貓B  ');
    await tester.pump();

    expect(saveCount, equals(0));

    await tester.tap(find.byTooltip('儲存'));
    await tester.pump();

    expect(saveCount, equals(1));
    expect(savedName, equals('  貓B  '));
    expect(savedBirthDate, equals(DateTime(2021, 5, 3)));
  });

  testWidgets('新增模式什麼都沒填就按 check，onSave 收到空字串與 null，卡片不檢查', (tester) async {
    int saveCount = 0;
    String? savedName;
    DateTime? savedBirthDate = DateTime(2000, 1, 1);
    await pumpCatBasicInfoCard(
      tester,
      mode: FormMode.create,
      onSave: (name, birthDate) {
        saveCount++;
        savedName = name;
        savedBirthDate = birthDate;
      }
    );

    await tester.tap(find.byTooltip('儲存'));
    await tester.pump();

    expect(saveCount, equals(1));
    expect(savedName, isEmpty);
    expect(savedBirthDate, isNull);
  });

  testWidgets('儲存中，check、close 不能按，名字欄位仍可輸入', (tester) async {
    int saveCount = 0;
    int cancelCount = 0;
    await pumpCatBasicInfoCard(
      tester,
      cat: Cat(catID: 1, name: '貓A', isArchived: false),
      mode: FormMode.edit,
      onSave: (name, birthDate) => saveCount++,
      onCancel: () => cancelCount++,
      isSaving: true
    );

    expect(iconButton(tester, Icons.check).onPressed, isNull);
    expect(iconButton(tester, Icons.close).onPressed, isNull);
    expect(field(tester, '名字 *').readOnly, isFalse);

    await tester.tap(find.byTooltip('儲存'));
    await tester.tap(find.byTooltip('取消'));
    await tester.pump();

    expect(saveCount, equals(0));
    expect(cancelCount, equals(0));
  });

  testWidgets('沒有傳 onSave、onCancel 時，check、close 不能按', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false), mode: FormMode.edit);

    expect(iconButton(tester, Icons.check).onPressed, isNull);
    expect(iconButton(tester, Icons.close).onPressed, isNull);
  });

  testWidgets('按 close，先還原成 cat 的資料，再呼叫 onCancel', (tester) async {
    int cancelCount = 0;
    String? nameAtCancel;
    String? birthDateAtCancel;
    await pumpCatBasicInfoCard(
      tester,
      cat: Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)),
      mode: FormMode.edit,
      onCancel: () {
        cancelCount++;
        nameAtCancel = fieldText(tester, '名字 *');
        birthDateAtCancel = fieldText(tester, '生日／領養日');
      }
    );

    await tester.enterText(findField('名字 *'), '貓B');
    await tester.pump();

    expect(fieldText(tester, '名字 *'), equals('貓B'));

    await openDateDialog(tester);
    await tapDialogButton(tester, '清除');

    expect(fieldText(tester, '生日／領養日'), isEmpty);

    await tester.tap(find.byTooltip('取消'));
    await tester.pump();

    expect(cancelCount, equals(1));
    expect(nameAtCancel, equals('貓A'));
    expect(birthDateAtCancel, equals('2021/05/03'));
  });
}

void testDatePicker() {
  testWidgets('編輯模式點日期欄位，以欄位目前的日期開啟日期對話框（欄位拿不到焦點也一樣）', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)), mode: FormMode.edit);

    expect(field(tester, '生日／領養日').canRequestFocus, isFalse);

    await openDateDialog(tester);

    expect(find.byType(DateDialog), findsOneWidget);
    expect(tester.widget<DateDialog>(find.byType(DateDialog)).initialDate, equals(DateTime(2021, 5, 3)));
    expect(tester.widget<DateDialog>(find.byType(DateDialog)).isRequired, isFalse);
    expect(find.descendant(of: find.byType(DateDialog), matching: find.widgetWithText(TextButton, '清除')), findsOneWidget);
  });

  testWidgets('選另一天再按「確定」，欄位顯示新日期，儲存時送出新日期', (tester) async {
    DateTime? savedBirthDate;
    await pumpCatBasicInfoCard(
      tester,
      cat: Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)),
      mode: FormMode.edit,
      onSave: (name, birthDate) => savedBirthDate = birthDate
    );

    await openDateDialog(tester);
    await pickDay(tester, '15');

    expect(find.byType(DateDialog), findsNothing);
    expect(fieldText(tester, '生日／領養日'), equals('2021/05/15'));

    await tester.tap(find.byTooltip('儲存'));
    await tester.pump();

    expect(savedBirthDate, equals(DateTime(2021, 5, 15)));
  });

  testWidgets('按「清除」，欄位變成空的，儲存時送出 null', (tester) async {
    int saveCount = 0;
    DateTime? savedBirthDate;
    await pumpCatBasicInfoCard(
      tester,
      cat: Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)),
      mode: FormMode.edit,
      onSave: (name, birthDate) {
        saveCount++;
        savedBirthDate = birthDate;
      }
    );

    await openDateDialog(tester);
    await tapDialogButton(tester, '清除');

    expect(fieldText(tester, '生日／領養日'), isEmpty);

    await tester.tap(find.byTooltip('儲存'));
    await tester.pump();

    expect(saveCount, equals(1));
    expect(savedBirthDate, isNull);
  });

  testWidgets('按「取消」，欄位不變，儲存時送出原本的日期', (tester) async {
    DateTime? savedBirthDate;
    await pumpCatBasicInfoCard(
      tester,
      cat: Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)),
      mode: FormMode.edit,
      onSave: (name, birthDate) => savedBirthDate = birthDate
    );

    await openDateDialog(tester);
    await tester.tap(find.descendant(of: find.byType(CalendarDatePicker), matching: find.text('15')));
    await tester.pumpAndSettle();
    await tapDialogButton(tester, '取消');

    expect(fieldText(tester, '生日／領養日'), equals('2021/05/03'));

    await tester.tap(find.byTooltip('儲存'));
    await tester.pump();

    expect(savedBirthDate, equals(DateTime(2021, 5, 3)));
  });

  testWidgets('新增模式點日期欄位，對話框沒有日期，也沒有「清除」', (tester) async {
    await pumpCatBasicInfoCard(tester, mode: FormMode.create);

    await openDateDialog(tester);

    expect(find.byType(DateDialog), findsOneWidget);
    expect(tester.widget<DateDialog>(find.byType(DateDialog)).initialDate, isNull);
    expect(find.descendant(of: find.byType(DateDialog), matching: find.widgetWithText(TextButton, '清除')), findsNothing);
  });

  testWidgets('檢視模式點日期欄位，不會開啟日期對話框', (tester) async {
    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)));

    await openDateDialog(tester);

    expect(find.byType(DateDialog), findsNothing);
  });
}

void testUpdate() {
  testWidgets('檢視中傳入新的 cat，顯示內容跟著更新，之後編輯時日期對話框也用新的日期', (tester) async {
    final CardParent parent = CardParent(Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)), FormMode.view);
    await parent.pump(tester);

    expect(fieldText(tester, '名字'), equals('貓A'));
    expect(fieldText(tester, '生日／領養日'), equals('2021/05/03'));

    // 名字與生日都換
    await parent.update(tester, cat: Cat(catID: 1, name: '貓B', isArchived: false, birthDate: DateTime(2022, 1, 9)));

    expect(fieldText(tester, '名字'), equals('貓B'));
    expect(fieldText(tester, '生日／領養日'), equals('2022/01/09'));

    // 有生日換成沒有生日
    await parent.update(tester, cat: Cat(catID: 1, name: '貓B', isArchived: false));

    expect(fieldText(tester, '名字'), equals('貓B'));
    expect(fieldText(tester, '生日／領養日'), equals('—'));

    // 再換回有生日，切到編輯後開啟日期對話框
    await parent.update(tester, cat: Cat(catID: 1, name: '貓B', isArchived: false, birthDate: DateTime(2023, 7, 20)));

    expect(fieldText(tester, '生日／領養日'), equals('2023/07/20'));

    await parent.update(tester, mode: FormMode.edit);
    await openDateDialog(tester);

    expect(tester.widget<DateDialog>(find.byType(DateDialog)).initialDate, equals(DateTime(2023, 7, 20)));
  });

  testWidgets('檢視 → 編輯：沒有日期時，「—」換成空的', (tester) async {
    final CardParent parent = CardParent(Cat(catID: 1, name: '貓A', isArchived: false), FormMode.view);
    await parent.pump(tester);

    expect(fieldText(tester, '生日／領養日'), equals('—'));

    await parent.update(tester, mode: FormMode.edit);

    expect(fieldText(tester, '名字 *'), equals('貓A'));
    expect(fieldText(tester, '生日／領養日'), isEmpty);
  });

  testWidgets('檢視 → 編輯：有日期時維持 yyyy/MM/dd', (tester) async {
    final CardParent parent = CardParent(Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)), FormMode.view);
    await parent.pump(tester);
    await parent.update(tester, mode: FormMode.edit);

    expect(fieldText(tester, '生日／領養日'), equals('2021/05/03'));
  });

  testWidgets('編輯中傳入新的 cat，不覆蓋輸入內容', (tester) async {
    final CardParent parent = CardParent(Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)), FormMode.view);
    await parent.pump(tester);
    await parent.update(tester, mode: FormMode.edit);

    await tester.enterText(findField('名字 *'), '貓C');
    await openDateDialog(tester);
    await tapDialogButton(tester, '清除');

    expect(fieldText(tester, '名字 *'), equals('貓C'));
    expect(fieldText(tester, '生日／領養日'), isEmpty);

    await parent.update(tester, cat: Cat(catID: 1, name: '貓B', isArchived: false, birthDate: DateTime(2022, 1, 9)));

    expect(fieldText(tester, '名字 *'), equals('貓C'));
    expect(fieldText(tester, '生日／領養日'), isEmpty);
  });

  testWidgets('編輯 → 檢視：不讀 cat，名字去掉前後空白，日期換成顯示格式', (tester) async {
    final CardParent parent = CardParent(Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)), FormMode.view);
    await parent.pump(tester);
    await parent.update(tester, mode: FormMode.edit);

    await tester.enterText(findField('名字 *'), '  貓B  ');
    await openDateDialog(tester);
    await tapDialogButton(tester, '清除');

    expect(fieldText(tester, '名字 *'), equals('  貓B  '));
    expect(fieldText(tester, '生日／領養日'), isEmpty);

    // 父層的 cat 仍是貓A
    await parent.update(tester, mode: FormMode.view);

    expect(fieldText(tester, '名字'), equals('貓B'));
    expect(fieldText(tester, '生日／領養日'), equals('—'));
  });

  testWidgets('按 close 後切回檢視，欄位顯示 cat 的資料', (tester) async {
    final CardParent parent = CardParent(Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)), FormMode.view);
    int cancelCount = 0;
    await parent.pump(tester, onCancel: () => cancelCount++);
    await parent.update(tester, mode: FormMode.edit);

    await tester.enterText(findField('名字 *'), '貓B');
    await openDateDialog(tester);
    await tapDialogButton(tester, '清除');

    expect(fieldText(tester, '名字 *'), equals('貓B'));
    expect(fieldText(tester, '生日／領養日'), isEmpty);

    await tester.tap(find.byTooltip('取消'));
    await tester.pump();

    expect(cancelCount, equals(1));
    expect(fieldText(tester, '名字 *'), equals('貓A'));
    expect(fieldText(tester, '生日／領養日'), equals('2021/05/03'));

    // 畫面收到 onCancel 後切回檢視
    await parent.update(tester, mode: FormMode.view);

    expect(fieldText(tester, '名字'), equals('貓A'));
    expect(fieldText(tester, '生日／領養日'), equals('2021/05/03'));
  });

  testWidgets('新增 → 檢視（卡片沒有重建）：比照編輯 → 檢視，不讀 cat', (tester) async {
    await withClock(Clock.fixed(DateTime(2024, 3, 10)), () async {
      final CardParent parent = CardParent(null, FormMode.create);
      await parent.pump(tester);

      await tester.enterText(findField('名字 *'), '  貓D  ');
      await openDateDialog(tester);
      await pickDay(tester, '15');

      expect(fieldText(tester, '名字 *'), equals('  貓D  '));
      expect(fieldText(tester, '生日／領養日'), equals('2024/03/15'));

      // 傳入和輸入內容不同的 cat，確認沒有讀它
      await parent.update(tester, cat: Cat(catID: 2, name: '貓X', isArchived: false, birthDate: DateTime(2020, 1, 1)), mode: FormMode.view);

      expect(fieldText(tester, '名字'), equals('貓D'));
      expect(fieldText(tester, '生日／領養日'), equals('2024/03/15'));
    });
  });
}

void testLayout() {
  testWidgets('檢視 → 編輯：兩個欄位的文字與標籤位置不變', (tester) async {
    final CardParent parent = CardParent(Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)), FormMode.view);
    await parent.pump(tester);

    Offset textTopLeft(String label) {
      return tester.getTopLeft(find.descendant(of: findField(label), matching: find.byType(EditableText)));
    }

    Offset labelTopLeft(String label) {
      return tester.getTopLeft(find.descendant(of: findField(label), matching: find.text(label)));
    }

    final Offset nameText = textTopLeft('名字');
    final Offset nameLabel = labelTopLeft('名字');
    final Offset birthDateText = textTopLeft('生日／領養日');
    final Offset birthDateLabel = labelTopLeft('生日／領養日');

    await parent.update(tester, mode: FormMode.edit);

    expect(textTopLeft('名字 *'), equals(nameText));
    expect(labelTopLeft('名字 *'), equals(nameLabel));
    expect(textTopLeft('生日／領養日'), equals(birthDateText));
    expect(labelTopLeft('生日／領養日'), equals(birthDateLabel));
  });

  testWidgets('新增模式（欄位是空的）：標籤一樣浮在外框線上，位置和編輯模式（欄位有值）相同', (tester) async {
    Offset labelTopLeft(String label) {
      return tester.getTopLeft(find.descendant(of: findField(label), matching: find.text(label)));
    }

    await pumpCatBasicInfoCard(tester, cat: Cat(catID: 1, name: '貓A', isArchived: false, birthDate: DateTime(2021, 5, 3)), mode: FormMode.edit);

    final Offset nameLabel = labelTopLeft('名字 *');
    final Offset birthDateLabel = labelTopLeft('生日／領養日');

    // 先換成別的 widget，讓卡片重新建立；直接 pump 同一個結構會沿用 State，欄位保留編輯時的值
    await tester.pumpWidget(const SizedBox());
    await pumpCatBasicInfoCard(tester, mode: FormMode.create);

    expect(fieldText(tester, '名字 *'), isEmpty);
    expect(fieldText(tester, '生日／領養日'), isEmpty);
    expect(labelTopLeft('名字 *'), equals(nameLabel));
    expect(labelTopLeft('生日／領養日'), equals(birthDateLabel));
  });
}
