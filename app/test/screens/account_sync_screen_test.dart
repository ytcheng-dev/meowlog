import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowlog/api/sync_api.dart';
import 'package:meowlog/models/sync_meta.dart';
import 'package:meowlog/providers/api_providers.dart';
import 'package:meowlog/screens/account_sync_screen.dart';
import 'package:meowlog/styles/layout_css.dart';
import 'package:meowlog/widgets/google_sign_in_button.dart';
import 'package:meowlog/widgets/load_error_view.dart';
import 'package:meowlog/widgets/sync_choice_dialog.dart';
import 'package:meowlog/widgets/syncing_dialog.dart';

import '../fakes/fake_sync_api.dart';

void main() {
  group('screens/account_sync_screen', () {
    testLoading();
    testSignedOutLayout();
    testSignedInLayout();
    testSignIn();
    testSyncByAction();
    testSyncChoice();
    testSyncingDialog();
    testSyncFailure();
    testSignOut();
  });
}

const String email = 'cat@example.com';

// 時間用本機時間轉成 UTC，顯示的文字不受執行測試的時區影響
final DateTime cloudUploadedAt = DateTime(2026, 10, 12, 21, 5).toUtc();
const String cloudUploadedAtText = '2026/10/12 21:05';

final DateTime localModifiedAt = DateTime(2026, 10, 20, 8, 15).toUtc();
const String localModifiedAtText = '2026/10/20 08:15';

final DateTime newSyncedAt = DateTime(2026, 10, 23, 9, 30).toUtc();
const String newSyncedAtText = '2026/10/23 09:30';

SyncMeta signedOut() => SyncMeta(syncMetaID: 1);

SyncMeta signedIn({DateTime? lastSyncedAt}) {
  return SyncMeta(syncMetaID: 1, googleAccountEmail: email, lastSyncedAt: lastSyncedAt);
}

// 兩邊貓的數量不同，對調時測得出來
CloudBackupSummary cloudBackup() => CloudBackupSummary(backupID: 'cloud-1', uploadedAt: cloudUploadedAt, catCount: 3);

SyncComparison comparison(SuggestedSyncAction action, {required CloudBackupSummary? cloud, DateTime? modifiedAt}) {
  return SyncComparison(
    suggestedAction: action,
    local: LocalSyncSummary(localModifiedAt: modifiedAt, catCount: 5),
    cloud: cloud
  );
}

// 從測試用的上一頁 push 待測畫面，才能驗證「沒有離開畫面」
Future<void> pumpAccountSyncScreen(WidgetTester tester, FakeSyncApi api) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [syncApiProvider.overrideWithValue(api)],
      retry: (retryCount, error) => null,
      child: MaterialApp(
        theme: lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AccountSyncScreen())
                ),
                child: const Text('上一頁')
              )
            )
          )
        )
      )
    )
  );

  await tester.tap(find.text('上一頁'));
  await tester.pumpAndSettle();
}

// 同步中對話框的進度圖示一直在轉，pumpAndSettle 會逾時；改用 pump 推進對話框的轉場
Future<void> pumpDialogTransition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> tapSignIn(WidgetTester tester) async {
  await tester.tap(find.byType(GoogleSignInButton));
}

Future<void> tapSync(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, '立即同步'));
}

Future<void> tapSignOut(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(TextButton, '登出'));
  await tester.pumpAndSettle();
}

// 模擬 Android 的返回鍵；標題列的返回箭頭被對話框的遮罩擋住，所以不用它
Future<void> pressBackKey(WidgetTester tester) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SystemChannels.navigation.name,
    SystemChannels.navigation.codec.encodeMethodCall(const MethodCall('popRoute')),
    (_) {}
  );
  await tester.pump();
}

Finder findDialogButton(String label) {
  return find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(TextButton, label));
}

Finder findChoiceDialogButton(String label) {
  return find.descendant(of: find.byType(SyncChoiceDialog), matching: find.widgetWithText(TextButton, label));
}

// 同步確認對話框裡，以標題找到那一張選項卡片
Finder findChoiceCard(String title) {
  return find.ancestor(
    of: find.descendant(of: find.byType(SyncChoiceDialog), matching: find.text(title)),
    matching: find.byType(InkWell)
  );
}

Future<void> selectChoice(WidgetTester tester, String title) async {
  await tester.tap(findChoiceCard(title));
  await tester.pumpAndSettle();
}

Finder findAccountCard() => find.widgetWithText(Card, '帳號');
Finder findSyncCard() => find.widgetWithText(Card, '同步');

Finder findSnackBar(String message) => find.widgetWithText(SnackBar, message);

void expectSyncingDialogOpen() {
  expect(find.byType(SyncingDialog), findsOneWidget);
}

void expectSyncingDialogClosed() {
  expect(find.byType(SyncingDialog), findsNothing);
}

void expectOnAccountSyncScreen() {
  expect(find.byType(AccountSyncScreen), findsOneWidget);
}

void expectSignedOutLayout() {
  expect(findAccountCard(), findsOneWidget);
  expect(find.byType(GoogleSignInButton), findsOneWidget);
  expect(find.widgetWithText(TextButton, '登出'), findsNothing);
  expect(findSyncCard(), findsNothing);
}

void expectSignedInLayout() {
  expect(find.descendant(of: findAccountCard(), matching: find.text(email)), findsOneWidget);
  expect(find.descendant(of: findAccountCard(), matching: find.widgetWithText(TextButton, '登出')), findsOneWidget);
  expect(find.byType(GoogleSignInButton), findsNothing);
  expect(findSyncCard(), findsOneWidget);
}

void expectLastSyncedAt(String text) {
  expect(find.descendant(of: findSyncCard(), matching: find.text(text)), findsOneWidget);
}

void expectRestoredDialog() {
  expect(find.descendant(of: find.byType(AlertDialog), matching: find.text('已還原備份')), findsOneWidget);
  expect(
    find.descendant(of: find.byType(AlertDialog), matching: find.text('已還原 $cloudUploadedAtText 上傳的備份。')),
    findsOneWidget
  );
  expect(findDialogButton('確定'), findsOneWidget);
}

void testLoading() {
  testWidgets('讀取中：標題列照常顯示，內容區留白', (tester) async {
    final FakeSyncApi api = FakeSyncApi()..viewGate = Completer<void>();
    await pumpAccountSyncScreen(tester, api);

    expect(api.viewCalls, equals(1));
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('帳號與同步')), findsOneWidget);
    expect(find.byType(Card), findsNothing);
    expect(find.byType(LoadErrorView), findsNothing);
  });

  testWidgets('讀取失敗：顯示 LoadErrorView，沒有卡片', (tester) async {
    final FakeSyncApi api = FakeSyncApi()..viewError = const ApiException(CommonErrorCode.internal);
    await pumpAccountSyncScreen(tester, api);

    expect(find.byType(LoadErrorView), findsOneWidget);
    expect(find.text('讀取失敗'), findsOneWidget);
    expect(find.byType(Card), findsNothing);
  });

  testWidgets('讀取失敗後按「重試」：再呼叫一次 view，拿到資料後顯示卡片', (tester) async {
    final FakeSyncApi api = FakeSyncApi()..viewError = const ApiException(CommonErrorCode.internal);
    await pumpAccountSyncScreen(tester, api);

    expect(find.byType(LoadErrorView), findsOneWidget);
    expect(api.viewCalls, equals(1));

    api
      ..viewError = null
      ..viewResult = signedIn();
    await tester.tap(find.widgetWithText(OutlinedButton, '重試'));
    await tester.pumpAndSettle();

    expect(api.viewCalls, equals(2));
    expect(find.byType(LoadErrorView), findsNothing);
    expectSignedInLayout();
  });
}

void testSignedOutLayout() {
  testWidgets('未登入：只有「帳號」卡片，有說明文字與 Google 登入按鈕', (tester) async {
    final FakeSyncApi api = FakeSyncApi()..viewResult = signedOut();
    await pumpAccountSyncScreen(tester, api);

    expectSignedOutLayout();
    expect(find.byType(Card), findsOneWidget);
    expect(
      find.descendant(
        of: findAccountCard(),
        matching: find.text('登入 Google 帳號後，資料會備份到你的 Google 雲端空間，換手機時可以取回。未登入時，資料只存在這支手機。')
      ),
      findsOneWidget
    );
    expect(find.descendant(of: findAccountCard(), matching: find.byType(GoogleSignInButton)), findsOneWidget);
  });
}

void testSignedInLayout() {
  testWidgets('已登入：「帳號」卡片顯示 email 與「登出」，有「同步」卡片與「立即同步」', (tester) async {
    final FakeSyncApi api = FakeSyncApi()..viewResult = signedIn();
    await pumpAccountSyncScreen(tester, api);

    expectSignedInLayout();
    expect(find.byType(Card), findsNWidgets(2));
    expect(find.descendant(of: findAccountCard(), matching: find.byIcon(Icons.account_circle)), findsOneWidget);
    expect(find.descendant(of: findSyncCard(), matching: find.text('最後同步時間')), findsOneWidget);
    expect(find.descendant(of: findSyncCard(), matching: find.widgetWithText(FilledButton, '立即同步')), findsOneWidget);
  });

  testWidgets('還沒同步過：最後同步時間顯示「尚未同步」', (tester) async {
    final FakeSyncApi api = FakeSyncApi()..viewResult = signedIn();
    await pumpAccountSyncScreen(tester, api);

    expectLastSyncedAt('尚未同步');
  });

  testWidgets('同步過：最後同步時間以 yyyy/MM/dd HH:mm 顯示', (tester) async {
    final FakeSyncApi api = FakeSyncApi()..viewResult = signedIn(lastSyncedAt: cloudUploadedAt);
    await pumpAccountSyncScreen(tester, api);

    expectLastSyncedAt(cloudUploadedAtText);
    expect(find.text('尚未同步'), findsNothing);
  });
}

void testSignIn() {
  testWidgets('登入成功：重新讀取，換成已登入的版面，接著呼叫 compareWithCloud', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedOut()
      ..compareWithCloudResult = comparison(SuggestedSyncAction.upload, cloud: null);
    await pumpAccountSyncScreen(tester, api);

    expectSignedOutLayout();
    expect(api.viewCalls, equals(1));

    api.viewResult = signedIn(lastSyncedAt: newSyncedAt);
    await tapSignIn(tester);
    await tester.pumpAndSettle();

    expect(api.signInCalls, equals(1));
    expect(api.viewCalls, greaterThan(1));
    expect(api.compareWithCloudCalls, equals(1));
    expect(api.uploadCalls, equals([null]));
    expectSignedInLayout();
    expectLastSyncedAt(newSyncedAtText);
    expect(findSnackBar('同步完成'), findsOneWidget);
  });

  testWidgets('取消登入（signInCanceled）：不顯示提示，不呼叫 compareWithCloud，維持未登入', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedOut()
      ..signInError = const ApiException(SyncErrorCode.signInCanceled);
    await pumpAccountSyncScreen(tester, api);

    await tapSignIn(tester);
    await tester.pumpAndSettle();

    expect(api.signInCalls, equals(1));
    expect(api.compareWithCloudCalls, equals(0));
    expect(find.byType(SnackBar), findsNothing);
    expectSyncingDialogClosed();
    expectSignedOutLayout();
  });

  testWidgets('登入失敗（internal）：顯示「登入失敗，請稍後再試」，不呼叫 compareWithCloud，維持未登入', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedOut()
      ..signInError = const ApiException(CommonErrorCode.internal);
    await pumpAccountSyncScreen(tester, api);

    await tapSignIn(tester);
    await tester.pumpAndSettle();

    expect(api.signInCalls, equals(1));
    expect(api.compareWithCloudCalls, equals(0));
    expect(findSnackBar('登入失敗，請稍後再試'), findsOneWidget);
    expectSyncingDialogClosed();
    expectSignedOutLayout();
  });

  testWidgets('登入成功後的同步失敗：維持登入，最後同步時間仍是「尚未同步」', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedOut()
      ..compareWithCloudError = const ApiException(SyncErrorCode.network);
    await pumpAccountSyncScreen(tester, api);

    api.viewResult = signedIn();
    await tapSignIn(tester);
    await tester.pumpAndSettle();

    expect(api.compareWithCloudCalls, equals(1));
    expect(findSnackBar('同步失敗，請確認網路連線後再試'), findsOneWidget);
    expectSyncingDialogClosed();
    expectSignedInLayout();
    expectLastSyncedAt('尚未同步');
  });
}

void testSyncByAction() {
  testWidgets('none：以雲端的 backupID 呼叫 markSynced，顯示「同步完成」，重新讀取後更新最後同步時間', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn(lastSyncedAt: cloudUploadedAt)
      ..compareWithCloudResult = comparison(SuggestedSyncAction.none, cloud: cloudBackup());
    await pumpAccountSyncScreen(tester, api);

    expectLastSyncedAt(cloudUploadedAtText);
    final int viewCallsBefore = api.viewCalls;

    api.viewResult = signedIn(lastSyncedAt: newSyncedAt);
    await tapSync(tester);
    await tester.pumpAndSettle();

    expect(api.compareWithCloudCalls, equals(1));
    expect(api.markSyncedCalls, equals(['cloud-1']));
    expect(api.uploadCalls, isEmpty);
    expect(api.restoreCalls, isEmpty);
    expect(findSnackBar('同步完成'), findsOneWidget);
    expect(api.viewCalls, greaterThan(viewCallsBefore));
    expectLastSyncedAt(newSyncedAtText);
    expectSyncingDialogClosed();
  });

  testWidgets('upload（雲端有備份）：以雲端的 backupID 呼叫 upload，顯示「同步完成」，重新讀取', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn(lastSyncedAt: cloudUploadedAt)
      ..compareWithCloudResult = comparison(SuggestedSyncAction.upload, cloud: cloudBackup());
    await pumpAccountSyncScreen(tester, api);

    final int viewCallsBefore = api.viewCalls;

    api.viewResult = signedIn(lastSyncedAt: newSyncedAt);
    await tapSync(tester);
    await tester.pumpAndSettle();

    expect(api.uploadCalls, equals(['cloud-1']));
    expect(api.markSyncedCalls, isEmpty);
    expect(api.restoreCalls, isEmpty);
    expect(findSnackBar('同步完成'), findsOneWidget);
    expect(api.viewCalls, greaterThan(viewCallsBefore));
    expectLastSyncedAt(newSyncedAtText);
  });

  testWidgets('upload（雲端沒有備份）：以 null 呼叫 upload', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..compareWithCloudResult = comparison(SuggestedSyncAction.upload, cloud: null);
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await tester.pumpAndSettle();

    expect(api.uploadCalls, equals([null]));
    expect(findSnackBar('同步完成'), findsOneWidget);
  });

  testWidgets('restore：以雲端的 backupID 呼叫 restore，顯示還原完成對話框，重新讀取，不顯示 SnackBar', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn(lastSyncedAt: localModifiedAt)
      ..compareWithCloudResult = comparison(SuggestedSyncAction.restore, cloud: cloudBackup());
    await pumpAccountSyncScreen(tester, api);

    final int viewCallsBefore = api.viewCalls;

    api.viewResult = signedIn(lastSyncedAt: newSyncedAt);
    await tapSync(tester);
    await tester.pumpAndSettle();

    expect(api.restoreCalls, equals(['cloud-1']));
    expect(api.uploadCalls, isEmpty);
    expect(api.markSyncedCalls, isEmpty);
    expectSyncingDialogClosed();
    expectRestoredDialog();
    expect(find.byType(SnackBar), findsNothing);
    expect(api.viewCalls, greaterThan(viewCallsBefore));
    expectLastSyncedAt(newSyncedAtText);
  });

  testWidgets('還原完成對話框按「確定」：關閉對話框，仍在這個畫面', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..compareWithCloudResult = comparison(SuggestedSyncAction.restore, cloud: cloudBackup());
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await tester.pumpAndSettle();

    expectRestoredDialog();

    await tester.tap(findDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expectOnAccountSyncScreen();
    expectSignedInLayout();
  });
}

void testSyncChoice() {
  testWidgets('choose：關閉同步中對話框後，顯示同步確認對話框與兩邊的時間、貓的數量', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..compareWithCloudResult = comparison(SuggestedSyncAction.choose, cloud: cloudBackup(), modifiedAt: localModifiedAt);
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await tester.pumpAndSettle();

    expectSyncingDialogClosed();
    expect(find.byType(SyncChoiceDialog), findsOneWidget);

    final Finder cloudCard = findChoiceCard('雲端備份');
    expect(find.descendant(of: cloudCard, matching: find.text(cloudUploadedAtText)), findsOneWidget);
    expect(find.descendant(of: cloudCard, matching: find.text('貓 3 隻')), findsOneWidget);

    final Finder localCard = findChoiceCard('這支手機');
    expect(find.descendant(of: localCard, matching: find.text(localModifiedAtText)), findsOneWidget);
    expect(find.descendant(of: localCard, matching: find.text('貓 5 隻')), findsOneWidget);

    expect(api.uploadCalls, isEmpty);
    expect(api.restoreCalls, isEmpty);
    expect(api.markSyncedCalls, isEmpty);
  });

  testWidgets('localModifiedAt 是 null：這支手機的時間顯示「尚未修改」', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..compareWithCloudResult = comparison(SuggestedSyncAction.choose, cloud: cloudBackup());
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await tester.pumpAndSettle();

    expect(find.descendant(of: findChoiceCard('這支手機'), matching: find.text('尚未修改')), findsOneWidget);
    expect(find.descendant(of: findChoiceCard('雲端備份'), matching: find.text(cloudUploadedAtText)), findsOneWidget);
  });

  testWidgets('按「取消」：不呼叫 upload、restore，不顯示提示，沒有同步中對話框', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..compareWithCloudResult = comparison(SuggestedSyncAction.choose, cloud: cloudBackup(), modifiedAt: localModifiedAt);
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await tester.pumpAndSettle();

    expect(find.byType(SyncChoiceDialog), findsOneWidget);

    await tester.tap(findChoiceDialogButton('取消'));
    await tester.pumpAndSettle();

    expect(find.byType(SyncChoiceDialog), findsNothing);
    expectSyncingDialogClosed();
    expect(api.uploadCalls, isEmpty);
    expect(api.restoreCalls, isEmpty);
    expect(api.markSyncedCalls, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expectOnAccountSyncScreen();
    expectSignedInLayout();
  });

  testWidgets('選「這支手機」按「確定」：以雲端的 backupID 呼叫 upload，顯示「同步完成」，重新讀取', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..compareWithCloudResult = comparison(SuggestedSyncAction.choose, cloud: cloudBackup(), modifiedAt: localModifiedAt);
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await tester.pumpAndSettle();
    await selectChoice(tester, '這支手機');

    final int viewCallsBefore = api.viewCalls;
    api.viewResult = signedIn(lastSyncedAt: newSyncedAt);
    await tester.tap(findChoiceDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(api.uploadCalls, equals(['cloud-1']));
    expect(api.restoreCalls, isEmpty);
    expect(find.byType(SyncChoiceDialog), findsNothing);
    expectSyncingDialogClosed();
    expect(findSnackBar('同步完成'), findsOneWidget);
    expect(api.viewCalls, greaterThan(viewCallsBefore));
    expectLastSyncedAt(newSyncedAtText);
  });

  testWidgets('選「雲端備份」按「確定」：以雲端的 backupID 呼叫 restore，顯示還原完成對話框，重新讀取', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..compareWithCloudResult = comparison(SuggestedSyncAction.choose, cloud: cloudBackup(), modifiedAt: localModifiedAt);
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await tester.pumpAndSettle();
    await selectChoice(tester, '雲端備份');

    final int viewCallsBefore = api.viewCalls;
    api.viewResult = signedIn(lastSyncedAt: newSyncedAt);
    await tester.tap(findChoiceDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(api.restoreCalls, equals(['cloud-1']));
    expect(api.uploadCalls, isEmpty);
    expect(find.byType(SyncChoiceDialog), findsNothing);
    expectSyncingDialogClosed();
    expectRestoredDialog();
    expect(find.byType(SnackBar), findsNothing);
    expect(api.viewCalls, greaterThan(viewCallsBefore));
    expectLastSyncedAt(newSyncedAtText);
  });
}

void testSyncingDialog() {
  testWidgets('compareWithCloud 與 upload 執行期間同步中對話框開著，upload 完成後關閉', (tester) async {
    final Completer<void> compareGate = Completer<void>();
    final Completer<void> uploadGate = Completer<void>();
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..compareWithCloudGate = compareGate
      ..uploadGate = uploadGate
      ..compareWithCloudResult = comparison(SuggestedSyncAction.upload, cloud: cloudBackup());
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await pumpDialogTransition(tester);

    expect(api.compareWithCloudCalls, equals(1));
    expect(api.uploadCalls, isEmpty);
    expectSyncingDialogOpen();

    compareGate.complete();
    await pumpDialogTransition(tester);

    expect(api.uploadCalls, equals(['cloud-1']));
    expectSyncingDialogOpen();
    expect(find.byType(SnackBar), findsNothing);

    uploadGate.complete();
    await tester.pumpAndSettle();

    expectSyncingDialogClosed();
    expect(findSnackBar('同步完成'), findsOneWidget);
    expectOnAccountSyncScreen();
  });

  testWidgets('選擇之後 restore 執行期間同步中對話框開著，完成後關閉，接著顯示還原完成對話框', (tester) async {
    final Completer<void> restoreGate = Completer<void>();
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..restoreGate = restoreGate
      ..compareWithCloudResult = comparison(SuggestedSyncAction.choose, cloud: cloudBackup(), modifiedAt: localModifiedAt);
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await tester.pumpAndSettle();
    await selectChoice(tester, '雲端備份');

    await tester.tap(findChoiceDialogButton('確定'));
    await pumpDialogTransition(tester);

    expect(api.restoreCalls, equals(['cloud-1']));
    expect(find.byType(SyncChoiceDialog), findsNothing);
    expectSyncingDialogOpen();
    expect(find.text('已還原備份'), findsNothing);

    restoreGate.complete();
    await tester.pumpAndSettle();

    expectSyncingDialogClosed();
    expectRestoredDialog();
    expectOnAccountSyncScreen();
  });

  testWidgets('同步中按返回鍵：同步中對話框仍然開著，不離開畫面；結束後關閉', (tester) async {
    final Completer<void> compareGate = Completer<void>();
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..compareWithCloudGate = compareGate
      ..compareWithCloudResult = comparison(SuggestedSyncAction.upload, cloud: cloudBackup());
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await pumpDialogTransition(tester);

    expectSyncingDialogOpen();

    await pressBackKey(tester);
    await pumpDialogTransition(tester);

    expectSyncingDialogOpen();
    expectOnAccountSyncScreen();

    compareGate.complete();
    await tester.pumpAndSettle();

    expectSyncingDialogClosed();
    expect(findSnackBar('同步完成'), findsOneWidget);
    expectOnAccountSyncScreen();
  });
}

void testSyncFailure() {
  testWidgets('network（compareWithCloud）：關閉同步中對話框，顯示「同步失敗，請確認網路連線後再試」', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..compareWithCloudError = const ApiException(SyncErrorCode.network);
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await tester.pumpAndSettle();

    expectSyncingDialogClosed();
    expect(findSnackBar('同步失敗，請確認網路連線後再試'), findsOneWidget);
    expect(api.uploadCalls, isEmpty);
    expect(api.restoreCalls, isEmpty);
    expect(api.markSyncedCalls, isEmpty);
    expectOnAccountSyncScreen();
  });

  testWidgets('reauthRequired（upload）：顯示「同步失敗，請重新登入」', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..compareWithCloudResult = comparison(SuggestedSyncAction.upload, cloud: cloudBackup())
      ..uploadError = const ApiException(SyncErrorCode.reauthRequired);
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await tester.pumpAndSettle();

    expect(api.uploadCalls, equals(['cloud-1']));
    expectSyncingDialogClosed();
    expect(findSnackBar('同步失敗，請重新登入'), findsOneWidget);
    expect(findSnackBar('同步完成'), findsNothing);
    expectOnAccountSyncScreen();
  });

  testWidgets('newerVersion（restore）：顯示「同步失敗，請先更新 App」，不顯示還原完成對話框', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..compareWithCloudResult = comparison(SuggestedSyncAction.restore, cloud: cloudBackup())
      ..restoreError = const ApiException(SyncErrorCode.newerVersion);
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await tester.pumpAndSettle();

    expect(api.restoreCalls, equals(['cloud-1']));
    expectSyncingDialogClosed();
    expect(findSnackBar('同步失敗，請先更新 App'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expectOnAccountSyncScreen();
  });

  testWidgets('comparisonOutdated（markSynced）：顯示「同步失敗，請稍後再試」', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..compareWithCloudResult = comparison(SuggestedSyncAction.none, cloud: cloudBackup())
      ..markSyncedError = const ApiException(SyncErrorCode.comparisonOutdated);
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await tester.pumpAndSettle();

    expect(api.markSyncedCalls, equals(['cloud-1']));
    expectSyncingDialogClosed();
    expect(findSnackBar('同步失敗，請稍後再試'), findsOneWidget);
    expectOnAccountSyncScreen();
  });

  testWidgets('internal（compareWithCloud）：顯示「同步失敗，請稍後再試」', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..compareWithCloudError = const ApiException(CommonErrorCode.internal);
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await tester.pumpAndSettle();

    expectSyncingDialogClosed();
    expect(findSnackBar('同步失敗，請稍後再試'), findsOneWidget);
    expectOnAccountSyncScreen();
  });

  testWidgets('同步確認之後 upload 失敗（network）：關閉同步中對話框，顯示失敗訊息，不顯示「同步完成」', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..compareWithCloudResult = comparison(SuggestedSyncAction.choose, cloud: cloudBackup(), modifiedAt: localModifiedAt)
      ..uploadError = const ApiException(SyncErrorCode.network);
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await tester.pumpAndSettle();
    await selectChoice(tester, '這支手機');
    await tester.tap(findChoiceDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(api.uploadCalls, equals(['cloud-1']));
    expectSyncingDialogClosed();
    expect(find.byType(SyncChoiceDialog), findsNothing);
    expect(findSnackBar('同步失敗，請確認網路連線後再試'), findsOneWidget);
    expect(findSnackBar('同步完成'), findsNothing);
    expectOnAccountSyncScreen();
  });

  testWidgets('同步確認之後 restore 失敗（reauthRequired）：顯示失敗訊息，不顯示還原完成對話框', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..compareWithCloudResult = comparison(SuggestedSyncAction.choose, cloud: cloudBackup(), modifiedAt: localModifiedAt)
      ..restoreError = const ApiException(SyncErrorCode.reauthRequired);
    await pumpAccountSyncScreen(tester, api);

    await tapSync(tester);
    await tester.pumpAndSettle();
    await selectChoice(tester, '雲端備份');
    await tester.tap(findChoiceDialogButton('確定'));
    await tester.pumpAndSettle();

    expect(api.restoreCalls, equals(['cloud-1']));
    expectSyncingDialogClosed();
    expect(find.byType(SyncChoiceDialog), findsNothing);
    expect(findSnackBar('同步失敗，請重新登入'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expectOnAccountSyncScreen();
  });
}

void testSignOut() {
  testWidgets('沒有尚未同步的異動：不顯示提醒，直接呼叫 signOut，重新讀取後換成未登入的版面', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..hasUnsyncedChangesResult = false;
    await pumpAccountSyncScreen(tester, api);

    final int viewCallsBefore = api.viewCalls;
    api.viewResult = signedOut();
    await tapSignOut(tester);

    expect(api.hasUnsyncedChangesCalls, equals(1));
    expect(api.signOutCalls, equals(1));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(api.viewCalls, greaterThan(viewCallsBefore));
    expectSignedOutLayout();
  });

  testWidgets('有尚未同步的異動：顯示登出前提醒，還不呼叫 signOut', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..hasUnsyncedChangesResult = true;
    await pumpAccountSyncScreen(tester, api);

    await tapSignOut(tester);

    expect(api.hasUnsyncedChangesCalls, equals(1));
    expect(api.signOutCalls, equals(0));
    expect(find.descendant(of: find.byType(AlertDialog), matching: find.text('有尚未同步的異動')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('登出後不會上傳這些異動。要保留這些異動，請先按「立即同步」再登出。')
      ),
      findsOneWidget
    );
    expect(findDialogButton('取消'), findsOneWidget);
    expect(findDialogButton('直接登出'), findsOneWidget);
  });

  testWidgets('登出前提醒按「取消」：關閉提醒，不呼叫 signOut，維持已登入', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..hasUnsyncedChangesResult = true;
    await pumpAccountSyncScreen(tester, api);

    await tapSignOut(tester);
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(findDialogButton('取消'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(api.signOutCalls, equals(0));
    expect(find.byType(SnackBar), findsNothing);
    expectOnAccountSyncScreen();
    expectSignedInLayout();
  });

  testWidgets('登出前提醒按「直接登出」：呼叫 signOut，換成未登入的版面', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..hasUnsyncedChangesResult = true;
    await pumpAccountSyncScreen(tester, api);

    await tapSignOut(tester);
    expect(api.signOutCalls, equals(0));

    api.viewResult = signedOut();
    await tester.tap(findDialogButton('直接登出'));
    await tester.pumpAndSettle();

    expect(api.signOutCalls, equals(1));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expectSignedOutLayout();
  });

  testWidgets('hasUnsyncedChanges 失敗：顯示「登出失敗，請稍後再試」，不呼叫 signOut，維持已登入', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..hasUnsyncedChangesError = const ApiException(CommonErrorCode.internal);
    await pumpAccountSyncScreen(tester, api);

    await tapSignOut(tester);

    expect(api.hasUnsyncedChangesCalls, equals(1));
    expect(api.signOutCalls, equals(0));
    expect(find.byType(AlertDialog), findsNothing);
    expect(findSnackBar('登出失敗，請稍後再試'), findsOneWidget);
    expectSignedInLayout();
  });

  testWidgets('signOut 失敗：顯示「登出失敗，請稍後再試」，維持已登入', (tester) async {
    final FakeSyncApi api = FakeSyncApi()
      ..viewResult = signedIn()
      ..hasUnsyncedChangesResult = false
      ..signOutError = const ApiException(CommonErrorCode.internal);
    await pumpAccountSyncScreen(tester, api);

    await tapSignOut(tester);

    expect(api.signOutCalls, equals(1));
    expect(findSnackBar('登出失敗，請稍後再試'), findsOneWidget);
    expectSignedInLayout();
  });
}
