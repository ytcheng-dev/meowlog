import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/cat_avatar.dart';

void main() {
  group('widgets/cat_avatar', () {
    testContent();
    testSize();
  });
}

Future<void> pumpCatAvatar(WidgetTester tester, {required double diameter}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: lightTheme,
      home: Scaffold(
        body: Center(
          child: CatAvatar(diameter: diameter)
        )
      )
    )
  );
}

void testContent() {
  testWidgets('顯示 CircleAvatar 與預設頭像', (tester) async {
    await pumpCatAvatar(tester, diameter: 80);

    expect(find.byType(CircleAvatar), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CircleAvatar),
        matching: find.image(const AssetImage('assets/images/default_headshot.png'))
      ),
      findsOneWidget
    );
  });

  testWidgets('預設頭像以 ClipOval 裁成圓形', (tester) async {
    await pumpCatAvatar(tester, diameter: 80);

    expect(
      find.descendant(of: find.byType(CircleAvatar), matching: find.byType(ClipOval)),
      findsOneWidget
    );
  });
}

void testSize() {
  testWidgets('直徑 80 時，頭像為 80×80', (tester) async {
    await pumpCatAvatar(tester, diameter: 80);

    expect(tester.getSize(find.byType(CircleAvatar)), equals(const Size(80, 80)));
  });

  testWidgets('直徑 72 時，頭像為 72×72', (tester) async {
    await pumpCatAvatar(tester, diameter: 72);

    expect(tester.getSize(find.byType(CircleAvatar)), equals(const Size(72, 72)));
  });
}
