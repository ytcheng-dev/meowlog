import 'package:flutter/material.dart';

import '../models/cat.dart';
import '../models/feed.dart';
import '../shared/format_util.dart';
import '../styles/layout_css.dart';
import '../view_data/feed_summary_data.dart';

const double _iconBoxSize = 40;
const double _acceptanceLabelWidth = 64;
const double _pillHeight = 32;
const double _pillNameMaxWidth = 64;
const double _noteNameWidth = 56;
const double _insetShadowHeight = 4;
const double _darkTopLineHeight = 1;

class FeedSummaryCard extends StatelessWidget {
  const FeedSummaryCard({super.key, required this.data, required this.onTap});

  final FeedSummaryData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      // 接受度區域的下方兩角由卡片裁切（元件規格「飼料卡片」）
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FeedBlock(feed: data.feed),
            // 顯示條件由 FeedSummaryData 決定：囤糧與沒有已評價的貓時是空的
            if (data.acceptanceGroups.isNotEmpty)
              _AcceptanceArea(groups: data.acceptanceGroups, notes: data.acceptanceNotes)
          ]
        )
      )
    );
  }
}

// 食用起訖時間（元件規格「飼料卡片」的「飼料區塊」）
String _dateRangeText(Feed feed) {
  final DateTime? startDate = feed.startDate;
  if (startDate == null) return '尚未開始';

  final DateTime? endDate = feed.endDate;

  return '${formatDate(startDate)}～${endDate == null ? '' : formatDate(endDate)}';
}

class _FeedBlock extends StatelessWidget {
  const _FeedBlock({required this.feed});

  final Feed feed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String? note = feed.note;

    return Padding(
      padding: const EdgeInsets.all(Spacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: _iconBoxSize,
            height: _iconBoxSize,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(CornerRadius.md)
            ),
            child: Icon(Icons.rice_bowl, color: colorScheme.onPrimaryContainer)
          ),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  feed.foodName,
                  style: textTheme.titleMedium?.copyWith(color: colorScheme.onSurface),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis
                ),
                const SizedBox(height: Spacing.xs),
                Text(
                  _dateRangeText(feed),
                  style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant)
                ),
                if (note != null) ...[
                  const SizedBox(height: Spacing.xs),
                  Text(
                    note,
                    style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurface),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis
                  )
                ]
              ]
            )
          )
        ]
      )
    );
  }
}

// 接受度區域：左右貼齊卡片邊緣，延伸到卡片底部。
// 底色用 Ink 畫在卡片的 Material 上，點這個區域時 InkWell 的水波紋才不會被底色蓋住
class _AcceptanceArea extends StatelessWidget {
  const _AcceptanceArea({required this.groups, required this.notes});

  final List<AcceptanceGroup> groups;
  final List<AcceptanceNoteLine> notes;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    // 亮色、深色分開指定（元件規格「飼料卡片」的配色表）
    final Color upperColor = isDark ? colorScheme.secondaryContainer.withValues(alpha: 0.35) : colorScheme.secondaryContainer;
    final Color pillColor = isDark ? colorScheme.secondaryContainer : colorScheme.surfaceContainerLowest;
    final Color lowerColor = colorScheme.secondaryContainer.withValues(alpha: 0.5);

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Ink(
              color: upperColor,
              padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < groups.length; i++) ...[
                    if (i > 0) const SizedBox(height: Spacing.sm),
                    _AcceptanceGroupRow(group: groups[i], pillColor: pillColor)
                  ]
                ]
              )
            ),
            if (notes.isNotEmpty)
              Ink(
                color: lowerColor,
                padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.sm, Spacing.lg, Spacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (int i = 0; i < notes.length; i++) ...[
                      if (i > 0) const SizedBox(height: Spacing.xs),
                      _AcceptanceNoteRow(line: notes[i])
                    ]
                  ]
                )
              )
          ]
        ),
        // 亮色：區域頂端的漸層，看起來像飼料區塊壓在區域上面。
        // 深色：背景很暗，陰影看不出來，改畫一條 1dp 的 outlineVariant 線（元件規格「飼料卡片」）
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: isDark ? _darkTopLineHeight : _insetShadowHeight,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: isDark
                  ? BoxDecoration(color: colorScheme.outlineVariant)
                  : BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [colorScheme.shadow.withValues(alpha: 0.08), colorScheme.shadow.withValues(alpha: 0)]
                      )
                    )
            )
          )
        )
      ]
    );
  }
}

// 上段的一列：接受度的文字（64dp 已包含和膠囊之間的間隔），右邊是貓名膠囊
class _AcceptanceGroupRow extends StatelessWidget {
  const _AcceptanceGroupRow({required this.group, required this.pillColor});

  final AcceptanceGroup group;
  final Color pillColor;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final TextStyle pillTextStyle = textTheme.bodyLarge ?? const TextStyle();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 和第一行的膠囊同高，文字垂直置中
        SizedBox(
          width: _acceptanceLabelWidth,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _pillHeight),
            child: Align(
              alignment: Alignment.centerLeft,
              heightFactor: 1,
              child: Text(
                group.acceptanceOptText,
                style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                // 一行的高度和膠囊的貓名（bodyLarge）相同，字型放大、膠囊變高時仍和膠囊垂直置中
                strutStyle: StrutStyle.fromTextStyle(pillTextStyle, forceStrutHeight: true),
                maxLines: 1,
                overflow: TextOverflow.ellipsis
              )
            )
          )
        ),
        Expanded(
          child: Wrap(
            spacing: Spacing.sm,
            runSpacing: Spacing.sm,
            children: [
              for (final Cat cat in group.cats) _CatPill(cat: cat, color: pillColor)
            ]
          )
        )
      ]
    );
  }
}

class _CatPill extends StatelessWidget {
  const _CatPill({required this.cat, required this.color});

  final Cat cat;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Ink(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
      decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _pillHeight, maxWidth: _pillNameMaxWidth),
        child: Align(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            cat.name,
            style: textTheme.bodyLarge?.copyWith(color: colorScheme.onSurface),
            maxLines: 1,
            overflow: TextOverflow.ellipsis
          )
        )
      )
    );
  }
}

// 下段的一行：貓名固定寬，讓每一行的備註從同一個位置開始
class _AcceptanceNoteRow extends StatelessWidget {
  const _AcceptanceNoteRow({required this.line});

  final AcceptanceNoteLine line;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextStyle? style = Theme.of(context).textTheme.bodySmall;

    return Row(
      children: [
        SizedBox(
          width: _noteNameWidth,
          child: Text(
            line.cat.name,
            style: style?.copyWith(color: colorScheme.onSurfaceVariant),
            maxLines: 1,
            overflow: TextOverflow.ellipsis
          )
        ),
        const SizedBox(width: Spacing.sm),
        Expanded(
          child: Text(
            line.note,
            style: style?.copyWith(color: colorScheme.onSurface),
            maxLines: 1,
            overflow: TextOverflow.ellipsis
          )
        )
      ]
    );
  }
}
