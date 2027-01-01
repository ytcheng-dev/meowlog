import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/feed_status.dart';
import '../models/cat.dart';
import '../models/feed.dart';
import '../models/feed_acceptance.dart';
import '../providers/api_providers.dart';
import '../styles/layout_css.dart';
import '../view_data/feed_summary_data.dart';
import '../widgets/feed_summary_card.dart';
import '../widgets/load_error_view.dart';
import './feed_detail_screen.dart';

// ① 每個監看各自是一個 StreamProvider（畫面實作規範第 3 段「合併多個監看」）
final _feedListProvider = StreamProvider.autoDispose.family<List<Feed>, FeedStatus>((ref, status) {
  return ref.watch(feedApiProvider).watchList(status: status);
});

final _acceptanceListProvider = StreamProvider.autoDispose<List<FeedAcceptance>>((ref) {
  return ref.watch(feedAcceptanceApiProvider).watchList();
});

// 卡片只列未封存的貓
final _catListProvider = StreamProvider.autoDispose<List<Cat>>((ref) {
  return ref.watch(catApiProvider).watchList(isArchived: false);
});

enum _MenuAction {
  stock,     // 囤糧
  history    // 歷史紀錄
}

// 空狀態文字裡的 add 圖示（飼料列表的畫面文件第 4 段）
const double _inlineIconSize = 20;

class FeedListScreen extends ConsumerWidget {
  const FeedListScreen({super.key, this.status = FeedStatus.current});

  final FeedStatus status;

  // ② 要監看哪些分類的飼料，只由建構子決定，不依其他監看的結果改變。
  //    首頁的空狀態要知道有沒有囤糧與歷史，所以三種都監看（飼料列表的畫面文件第 4 段）
  List<FeedStatus> get _watchedStatuses => status == FeedStatus.current ? FeedStatus.values : [status];

  String get _title => switch (status) {
    FeedStatus.current => '飼料',
    FeedStatus.stock => '囤糧',
    FeedStatus.history => '歷史紀錄'
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Map<FeedStatus, AsyncValue<List<Feed>>> feedsByStatus = {
      for (final FeedStatus watched in _watchedStatuses) watched: ref.watch(_feedListProvider(watched))
    };
    final AsyncValue<List<FeedAcceptance>> acceptancesAsync = ref.watch(_acceptanceListProvider);
    final AsyncValue<List<Cat>> catsAsync = ref.watch(_catListProvider);

    final List<AsyncValue<Object>> watchedAsyncValues = [...feedsByStatus.values, acceptancesAsync, catsAsync];

    // ③ 依序判斷：讀取失敗 → 讀取中 → 全部都有資料
    final Widget body;
    if (watchedAsyncValues.any((asyncValue) => asyncValue.hasError)) {
      body = LoadErrorView(onRetry: () => _retry(ref));
    }
    else if (watchedAsyncValues.any((asyncValue) => !asyncValue.hasValue)) {
      body = const SizedBox.shrink();
    }
    else {
      // ④ 組合的邏輯在 view_data/，畫面只把三份資料交給它
      final List<FeedSummaryData> summaries = buildFeedSummaryData(
        feeds: feedsByStatus[status]!.requireValue,
        acceptances: acceptancesAsync.requireValue,
        cats: catsAsync.requireValue
      );
      // 空狀態只依列表是否為空選擇顯示的內容，寫在畫面裡（畫面實作規範第 3 段）
      body = summaries.isEmpty ? _buildEmpty(context, feedsByStatus) : _buildList(context, summaries);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: [
          // 讀取中、讀取失敗也照常顯示：標題列的按鈕與選單不需要飼料的資料
          if (status != FeedStatus.history)
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: '新增飼料',
              onPressed: () => _push(context, const FeedDetailScreen.create())
            ),
          if (status == FeedStatus.current) _buildMenu(context)
        ]
      ),
      body: body
    );
  }

  Widget _buildMenu(BuildContext context) {
    return PopupMenuButton<_MenuAction>(
      icon: const Icon(Icons.more_vert),
      tooltip: '更多選項',
      onSelected: (action) {
        switch (action) {
          case _MenuAction.stock:
            _push(context, const FeedListScreen(status: FeedStatus.stock));
          case _MenuAction.history:
            _push(context, const FeedListScreen(status: FeedStatus.history));
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: _MenuAction.stock, child: Text('囤糧')),
        const PopupMenuItem(value: _MenuAction.history, child: Text('歷史紀錄'))
      ]
    );
  }

  // ⑤ 重試時 invalidate 這個畫面監看的所有 StreamProvider，不只是失敗的那一個
  void _retry(WidgetRef ref) {
    for (final FeedStatus watched in _watchedStatuses) {
      ref.invalidate(_feedListProvider(watched));
    }
    ref.invalidate(_acceptanceListProvider);
    ref.invalidate(_catListProvider);
  }

  Widget _buildList(BuildContext context, List<FeedSummaryData> summaries) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.lg, Spacing.lg, Spacing.xxl),
      itemCount: summaries.length,
      separatorBuilder: (context, index) => const SizedBox(height: Spacing.md),
      itemBuilder: (context, index) => FeedSummaryCard(
        data: summaries[index],
        onTap: () => _push(context, FeedDetailScreen.view(feedID: summaries[index].feed.feedID))
      )
    );
  }

  Widget _buildEmpty(BuildContext context, Map<FeedStatus, AsyncValue<List<Feed>>> feedsByStatus) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextStyle? style = Theme.of(context).textTheme.bodyLarge?.copyWith(color: colorScheme.onSurfaceVariant);

    // 只有首頁監看囤糧與歷史
    bool hasFeeds(FeedStatus watched) => feedsByStatus[watched]!.requireValue.isNotEmpty;
    final bool hasStock = status == FeedStatus.current && hasFeeds(FeedStatus.stock);
    final bool hasHistory = status == FeedStatus.current && hasFeeds(FeedStatus.history);

    final List<InlineSpan> message = switch (status) {
      FeedStatus.current when hasStock || hasHistory => const [TextSpan(text: '目前沒有正在食用的飼料')],
      FeedStatus.current => [const TextSpan(text: '目前沒有任何飼料，點右上角的'), _addIconSpan(style), const TextSpan(text: '新增')],
      FeedStatus.stock => [const TextSpan(text: '目前沒有囤糧，點右上角的'), _addIconSpan(style), const TextSpan(text: '新增')],
      FeedStatus.history => const [TextSpan(text: '目前沒有歷史紀錄')]
    };

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text.rich(TextSpan(children: message), style: style, textAlign: TextAlign.center),
          if (hasStock) ...[
            const SizedBox(height: Spacing.md),
            OutlinedButton(
              onPressed: () => _push(context, const FeedListScreen(status: FeedStatus.stock)),
              child: const Text('查看囤糧')
            )
          ]
        ]
      )
    );
  }

  // 和文字同色、垂直置中，前後不加空格
  InlineSpan _addIconSpan(TextStyle? style) {
    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: Icon(Icons.add, size: _inlineIconSize, color: style?.color)
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }
}
