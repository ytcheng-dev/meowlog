import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/sync_api.dart';
import '../models/sync_meta.dart';
import '../providers/api_providers.dart';
import '../shared/format_util.dart';
import '../styles/layout_css.dart';
import '../widgets/google_sign_in_button.dart';
import '../widgets/load_error_view.dart';
import '../widgets/sync_choice_dialog.dart';
import '../widgets/syncing_dialog.dart';
import './util/snack_bar_util.dart';

// 一次性讀取：會改變同步狀態的操作成功後，畫面以 ref.invalidate 重新讀取
final _syncMetaProvider = FutureProvider.autoDispose<SyncMeta>((ref) {
  return ref.watch(syncApiProvider).view();
});

const EdgeInsets _contentPadding = EdgeInsets.fromLTRB(Spacing.lg, Spacing.lg, Spacing.lg, Spacing.xxl);

class AccountSyncScreen extends ConsumerStatefulWidget {
  const AccountSyncScreen({super.key});

  @override
  ConsumerState<AccountSyncScreen> createState() => _AccountSyncScreenState();
}

class _AccountSyncScreenState extends ConsumerState<AccountSyncScreen> {
  @override
  Widget build(BuildContext context) {
    final AsyncValue<SyncMeta> syncMetaAsync = ref.watch(_syncMetaProvider);
    final SyncMeta? syncMeta = syncMetaAsync.value;

    final Widget body;
    if (syncMetaAsync.hasError) {
      body = LoadErrorView(onRetry: () => ref.invalidate(_syncMetaProvider));
    }
    else if (syncMeta == null) {
      // 讀取中：留白（介面設計規範 3.4）
      body = const SizedBox.shrink();
    }
    else {
      body = _buildContent(syncMeta);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('帳號與同步')),
      body: body
    );
  }

  // 未登入時只有「帳號」卡片
  Widget _buildContent(SyncMeta syncMeta) {
    final String? email = syncMeta.googleAccountEmail;

    return ListView(
      padding: _contentPadding,
      children: [
        _buildAccountCard(email),
        if (email != null) ...[
          const SizedBox(height: Spacing.md),
          _buildSyncCard(syncMeta.lastSyncedAt)
        ]
      ]
    );
  }

  Widget _buildAccountCard(String? email) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildCardHeader(
              '帳號',
              action: email == null ? null : TextButton(onPressed: _signOut, child: const Text('登出'))
            ),
            const SizedBox(height: Spacing.sm),
            if (email == null) ...[
              Text(
                '登入 Google 帳號後，資料會備份到你的 Google 雲端空間，換手機時可以取回。未登入時，資料只存在這支手機。',
                style: textTheme.bodyLarge?.copyWith(color: colorScheme.onSurfaceVariant)
              ),
              const SizedBox(height: Spacing.md),
              Center(child: GoogleSignInButton(onPressed: _signIn))
            ]
            else
              Row(
                children: [
                  Icon(Icons.account_circle, color: colorScheme.onSurfaceVariant),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: Text(
                      email,
                      style: textTheme.bodyLarge?.copyWith(color: colorScheme.onSurface),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis
                    )
                  )
                ]
              )
          ]
        )
      )
    );
  }

  // 「尚未同步」與最後同步時間在同一個位置，第一次同步完成時版面不跳動
  Widget _buildSyncCard(DateTime? lastSyncedAt) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildCardHeader('同步'),
            const SizedBox(height: Spacing.sm),
            Text('最後同步時間', style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant)),
            Text(
              lastSyncedAt == null ? '尚未同步' : formatDateTime(lastSyncedAt),
              style: textTheme.bodyLarge?.copyWith(color: colorScheme.onSurface)
            ),
            const SizedBox(height: Spacing.md),
            FilledButton(onPressed: _sync, child: const Text('立即同步'))
          ]
        )
      )
    );
  }

  // 區塊卡片的第一列：左邊區塊標題，右邊放這個區塊的動作按鈕
  Widget _buildCardHeader(String title, {Widget? action}) {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          ?action
        ]
      )
    );
  }

  // 第 4 塊（使用者實作）：登入，成功後接同步流程
  Future<void> _signIn() async {
    final SyncApi api = ref.read(syncApiProvider);

    try {
      await api.signIn();

      if (!mounted) return;
      ref.invalidate(_syncMetaProvider);
    }
    catch (e) {
      final ApiErrorCode? code = e is ApiException ? e.code : null;

      if (code != SyncErrorCode.signInCanceled && mounted) {
        showSnackBarMessage(context, '登入失敗，請稍後再試');
      }

      return;
    }

    await _sync();
  }

  // 同步流程：比較，再依建議的動作執行；choose 時關閉同步中對話框，交給使用者選
  Future<void> _sync() async {
    final SyncApi api = ref.read(syncApiProvider);

    final SyncComparison? comparison = await _runWithSyncingDialog(() async {
      final SyncComparison c = await api.compareWithCloud();
      switch (c.suggestedAction) {
        case SuggestedSyncAction.none:
          await api.markSynced(expectedCloudBackupID: c.cloud!.backupID);
        case SuggestedSyncAction.upload:
          await api.upload(expectedCloudBackupID: c.cloud?.backupID);
        case SuggestedSyncAction.restore:
          await api.restore(expectedCloudBackupID: c.cloud!.backupID);
        case SuggestedSyncAction.choose:
          break;
      }
      return c;
    });
    if (comparison == null || !mounted) return;

    switch (comparison.suggestedAction) {
      case SuggestedSyncAction.none:
      case SuggestedSyncAction.upload:
        ref.invalidate(_syncMetaProvider);
        showSnackBarMessage(context, '同步完成');
      case SuggestedSyncAction.restore:
        ref.invalidate(_syncMetaProvider);
        await _showRestoredDialog(comparison.cloud!.uploadedAt);
      case SuggestedSyncAction.choose:
        await _chooseAndSync(comparison);
    }
  }

  // 同步確認對話框：使用者選擇後上傳或還原；取消時不同步，也不提示
  Future<void> _chooseAndSync(SyncComparison comparison) async {
    final CloudBackupSummary cloud = comparison.cloud!;
    final SyncChoice? choice = await showSyncChoiceDialog(
      context,
      cloudUploadedAt: cloud.uploadedAt,
      cloudCatCount: cloud.catCount,
      localModifiedAt: comparison.local.localModifiedAt,
      localCatCount: comparison.local.catCount
    );
    if (choice == null || !mounted) return;

    final SyncApi api = ref.read(syncApiProvider);
    final SyncChoice? done = await _runWithSyncingDialog(() async {
      switch (choice) {
        case SyncChoice.local:
          await api.upload(expectedCloudBackupID: cloud.backupID);
        case SyncChoice.cloud:
          await api.restore(expectedCloudBackupID: cloud.backupID);
      }
      return choice;
    });
    if (done == null || !mounted) return;

    ref.invalidate(_syncMetaProvider);
    switch (done) {
      case SyncChoice.local:
        showSnackBarMessage(context, '同步完成');
      case SyncChoice.cloud:
        await _showRestoredDialog(cloud.uploadedAt);
    }
  }

  // 開啟同步中對話框、執行 action、關閉同步中對話框；失敗時提示
  // action 裡只放 api 的呼叫，所以關閉的一定是同步中對話框
  // 成功時回傳 action 的結果，失敗時回傳 null（已經提示過）
  Future<T?> _runWithSyncingDialog<T>(Future<T> Function() action) async {
    unawaited(showSyncingDialog(context));
    try {
      final T result = await action();
      if (mounted) Navigator.of(context).pop();
      return result;
    }
    catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        showSnackBarMessage(context, '同步失敗，${_syncFailureMessage(e)}');
      }
      return null;
    }
  }

  // 錯誤碼與訊息的對應見帳號與同步的畫面文件的「同步失敗」
  String _syncFailureMessage(Object error) {
    final ApiErrorCode? code = error is ApiException ? error.code : null;
    if (code == SyncErrorCode.network) return '請確認網路連線後再試';
    if (code == SyncErrorCode.reauthRequired) return '請重新登入';
    if (code == SyncErrorCode.newerVersion) return '請先更新 App';
    return '請稍後再試';
  }

  // 還原完成對話框：時間是還原的那一份備份的上傳時間
  Future<void> _showRestoredDialog(DateTime uploadedAt) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('已還原備份'),
        content: Text('已還原 ${formatDateTime(uploadedAt)} 上傳的備份。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('確定')
          )
        ]
      )
    );
  }

  // 第 4 塊（使用者實作）：登出，有尚未同步的異動時先顯示登出前提醒
  Future<void> _signOut() async {
    final SyncApi api = ref.read(syncApiProvider);

    try {
      final bool hasChanged = await api.hasUnsyncedChanges();
      bool? confirmed;
      if (hasChanged && mounted) {
        confirmed = await showDialog<bool>(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: const Text('有尚未同步的異動'),
              content: const Text('登出後不會上傳這些異動。要保留這些異動，請先按「立即同步」再登出。'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('取消')
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('直接登出')
                )
              ]
            );
          }
        );
      }

      if (!hasChanged || (confirmed == true)) {
        await api.signOut();

        if (mounted) {
          ref.invalidate(_syncMetaProvider);
        }
      }
    }
    catch (e) {
      if (mounted) {
        showSnackBarMessage(context, '登出失敗，請稍後再試');
      }
    }
  }
}
