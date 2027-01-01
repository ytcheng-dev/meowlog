import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/providers/api_providers.dart';
import 'package:meowlog/screens/account_sync_screen.dart';
import 'package:meowlog/screens/settings_screen.dart';
import 'package:meowlog/styles/layout_css.dart';

import '../fakes/fake_sync_api.dart';

void main() {
  group('screens/settings_screen', () {
    testAppBar();
    testFloatingActionButton();
    testAccountSyncTile();
  });
}

Future<void> pumpSettingsScreen(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [syncApiProvider.overrideWithValue(FakeSyncApi())],
      retry: (retryCount, error) => null,
      child: MaterialApp(
        theme: lightTheme,
        home: const SettingsScreen()
      )
    )
  );
}

void testAppBar() {
  testWidgets('AppBar 標題為「設定」', (tester) async {
    await pumpSettingsScreen(tester);

    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('設定')),
      findsOneWidget
    );
  });
}

void testFloatingActionButton() {
  testWidgets('不顯示浮動按鈕', (tester) async {
    await pumpSettingsScreen(tester);

    expect(find.byType(FloatingActionButton), findsNothing);
  });
}

void testAccountSyncTile() {
  testWidgets('只有一列「帳號與同步」，左邊是 backup，右邊是 chevron_right', (tester) async {
    await pumpSettingsScreen(tester);

    expect(find.byType(ListTile), findsOneWidget);

    final Finder tile = find.widgetWithText(ListTile, '帳號與同步');
    expect(tile, findsOneWidget);
    expect(find.descendant(of: tile, matching: find.byIcon(Icons.backup_outlined)), findsOneWidget);
    expect(find.descendant(of: tile, matching: find.byIcon(Icons.chevron_right)), findsOneWidget);
  });

  testWidgets('點「帳號與同步」進入帳號與同步畫面', (tester) async {
    await pumpSettingsScreen(tester);
    expect(find.byType(AccountSyncScreen), findsNothing);

    await tester.tap(find.widgetWithText(ListTile, '帳號與同步'));
    await tester.pumpAndSettle();

    expect(find.byType(AccountSyncScreen), findsOneWidget);
  });
}
