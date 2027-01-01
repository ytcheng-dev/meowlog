import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/google_sign_in_button.dart';

void main() {
  group('widgets/google_sign_in_button', () {
    testContent();
    testSemantics();
    testCallbacks();
  });
}

// 深色模式的測試傳入 darkTheme，其他一律 lightTheme
Future<void> pumpGoogleSignInButton(WidgetTester tester, {ThemeData? theme, VoidCallback? onPressed}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? lightTheme,
      home: Scaffold(
        body: Center(
          child: GoogleSignInButton(onPressed: onPressed ?? () {})
        )
      )
    )
  );
}

String imageAssetName(WidgetTester tester) {
  final Ink ink = tester.widget<Ink>(find.descendant(of: find.byType(GoogleSignInButton), matching: find.byType(Ink)));
  final DecorationImage image = (ink.decoration! as BoxDecoration).image!;
  return (image.image as AssetImage).assetName;
}

void testContent() {
  testWidgets('亮色模式使用 sign_in_light.png', (tester) async {
    await pumpGoogleSignInButton(tester);

    expect(imageAssetName(tester), equals('assets/images/google/sign_in_light.png'));
  });

  testWidgets('深色模式使用 sign_in_dark.png', (tester) async {
    await pumpGoogleSignInButton(tester, theme: darkTheme);

    expect(imageAssetName(tester), equals('assets/images/google/sign_in_dark.png'));
  });

  testWidgets('大小為 216×48', (tester) async {
    await pumpGoogleSignInButton(tester);

    expect(tester.getSize(find.byType(GoogleSignInButton)), equals(const Size(216, 48)));
  });
}

void testSemantics() {
  testWidgets('無障礙標籤為「Sign in with Google」、是按鈕，而且只朗讀一次', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpGoogleSignInButton(tester);

    expect(find.bySemanticsLabel('Sign in with Google'), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(GoogleSignInButton)),
      isSemantics(label: 'Sign in with Google', isButton: true, hasTapAction: true)
    );
    handle.dispose();
  });
}

void testCallbacks() {
  testWidgets('點按鈕會呼叫 onPressed', (tester) async {
    int pressCount = 0;
    await pumpGoogleSignInButton(tester, onPressed: () => pressCount++);

    await tester.tap(find.byType(GoogleSignInButton));
    await tester.pump();

    expect(pressCount, equals(1));
  });
}
