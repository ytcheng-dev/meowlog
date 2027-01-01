import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/providers/api_providers.dart';
import 'package:meowlog/screens/cat_overview_screen.dart';
import 'package:meowlog/screens/feed_list_screen.dart';
import 'package:meowlog/screens/main_screen.dart';
import 'package:meowlog/screens/settings_screen.dart';
import 'package:meowlog/styles/layout_css.dart';

import '../fakes/fake_cat_api.dart';
import '../fakes/fake_feed_acceptance_api.dart';
import '../fakes/fake_feed_api.dart';

void main() {
  group('screens/main_screen', () {
    testNavigationBar();
    testTabSwitching();
  });
}

Future<void> pumpMainScreen(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        catApiProvider.overrideWithValue(FakeCatApi()),
        feedApiProvider.overrideWithValue(FakeFeedApi()),
        feedAcceptanceApiProvider.overrideWithValue(FakeFeedAcceptanceApi())
      ],
      retry: (retryCount, error) => null,
      child: MaterialApp(
        theme: lightTheme,
        home: const MainScreen()
      )
    )
  );
}

Finder findNavigationLabel(String label) {
  return find.descendant(of: find.byType(NavigationBar), matching: find.text(label));
}

// IndexedStack 沒顯示的分頁位於 Offstage 內，find.byType 預設會略過，
// 所以只有目前顯示的分頁找得到
void expectVisibleTab(Type visibleTab) {
  for (final Type tab in [CatOverviewScreen, FeedListScreen, SettingsScreen]) {
    expect(find.byType(tab), tab == visibleTab ? findsOneWidget : findsNothing);
  }
}

void testNavigationBar() {
  testWidgets('導覽列有貓咪、飼料、設定三個項目', (tester) async {
    await pumpMainScreen(tester);

    expect(find.byType(NavigationDestination), findsNWidgets(3));
    expect(findNavigationLabel('貓咪'), findsOneWidget);
    expect(findNavigationLabel('飼料'), findsOneWidget);
    expect(findNavigationLabel('設定'), findsOneWidget);
  });
}

void testTabSwitching() {
  testWidgets('初始顯示貓咪分頁', (tester) async {
    await pumpMainScreen(tester);

    expectVisibleTab(CatOverviewScreen);
  });

  testWidgets('點飼料切換到飼料分頁', (tester) async {
    await pumpMainScreen(tester);

    await tester.tap(findNavigationLabel('飼料'));
    await tester.pump();

    expectVisibleTab(FeedListScreen);
  });

  testWidgets('點設定切換到設定分頁', (tester) async {
    await pumpMainScreen(tester);

    await tester.tap(findNavigationLabel('設定'));
    await tester.pump();

    expectVisibleTab(SettingsScreen);
  });

  testWidgets('從其他分頁點貓咪切換回貓咪分頁', (tester) async {
    await pumpMainScreen(tester);

    await tester.tap(findNavigationLabel('設定'));
    await tester.pump();

    expectVisibleTab(SettingsScreen);

    await tester.tap(findNavigationLabel('貓咪'));
    await tester.pump();

    expectVisibleTab(CatOverviewScreen);
  });
}
