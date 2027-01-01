import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cat.dart';
import '../providers/api_providers.dart';
import '../styles/layout_css.dart';
import '../widgets/add_cat_button.dart';
import '../widgets/add_cat_card.dart';
import '../widgets/cat_summary_card.dart';
import '../widgets/load_error_view.dart';
import './cat_profile_screen.dart';

final _catListProvider = StreamProvider.autoDispose.family<List<Cat>, bool>((ref, isArchived) {
  return ref.watch(catApiProvider).watchList(isArchived: isArchived);
});

enum _MenuAction {
  archivedCats    // 已封存的貓
}

class CatOverviewScreen extends ConsumerWidget {
  const CatOverviewScreen({super.key, this.isArchived = false});

  final bool isArchived;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Cat>> catsAsync = ref.watch(_catListProvider(isArchived));
    final List<Cat>? cats = catsAsync.value;

    final Widget body;
    if (catsAsync.hasError) {
      body = LoadErrorView(onRetry: () => ref.invalidate(_catListProvider(isArchived)));
    }
    else if (cats == null) {
      body = const SizedBox.shrink();
    }
    else if (cats.isEmpty) {
      body = _buildEmpty(context);
    }
    else {
      body = _buildGrid(context, cats);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isArchived ? '已封存的貓' : '貓咪'),
        actions: [
          // 讀取中、讀取失敗也照常顯示：選單不需要貓的資料（介面設計規範 3.4）
          if (!isArchived) _buildMenu(context)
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
          case _MenuAction.archivedCats:
            _push(context, const CatOverviewScreen(isArchived: true));
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: _MenuAction.archivedCats, child: Text('已封存的貓'))
      ]
    );
  }

  Widget _buildEmpty(BuildContext context) {
    if (!isArchived) {
      return Center(
        child: AddCatButton(onPressed: () => _push(context, const CatProfileScreen.create()))
      );
    }

    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Center(
      child: Text(
        '沒有已封存的貓',
        style: textTheme.bodyLarge?.copyWith(color: colorScheme.onSurfaceVariant)
      )
    );
  }

  Widget _buildGrid(BuildContext context, List<Cat> cats) {
    return GridView(
      padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.lg, Spacing.lg, Spacing.xxl),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: Spacing.md,
        crossAxisSpacing: Spacing.md,
        // 新增卡片與貓咪卡片同高
        mainAxisExtent: CatSummaryCard.height(context)
      ),
      children: [
        for (final Cat cat in cats)
          CatSummaryCard(
            cat: cat,
            onTap: () => _push(context, CatProfileScreen.view(catID: cat.catID))
          ),
        if (!isArchived)
          AddCatCard(onTap: () => _push(context, const CatProfileScreen.create()))
      ]
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }
}
