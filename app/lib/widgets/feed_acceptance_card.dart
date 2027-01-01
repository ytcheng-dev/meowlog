import 'package:flutter/material.dart';

import '../models/cat.dart';
import '../styles/layout_css.dart';
import '../view_data/cat_acceptance_data.dart';
import './acceptance_note_dialog.dart';
import './option_chip_group.dart';

const double _headerHeight = 48;
const double _noteRowMinHeight = 48;
const double _editIconSize = 20;
const double _archivedIconSize = 20;

// 列出的貓與順序由畫面決定，卡片照傳入的順序顯示，不篩選、不排序
// 點晶片、按備註對話框的「確定」只透過 callback 回報；是否儲存、儲存中是否忽略點擊，由畫面決定
class FeedAcceptanceCard extends StatelessWidget {
  const FeedAcceptanceCard({
    super.key,
    required this.rows,
    required this.acceptanceOptions,
    required this.isEnabled,
    required this.onAcceptanceSelected,
    required this.onNoteSubmitted
  });

  final List<CatAcceptanceData> rows;
  // 照傳入的順序顯示，卡片不排序
  final List<String> acceptanceOptions;
  // false 時晶片停用、備註列不能點
  final bool isEnabled;
  // 點未選取的晶片傳入它的文字，點已選取的晶片傳入 null
  final void Function(int catID, String? acceptanceOptText) onAcceptanceSelected;
  // 按備註對話框的「確定」時回報原始文字，不去掉前後空白；按「取消」等關閉方式不回報
  final void Function(int catID, String note) onNoteSubmitted;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextTheme textTheme = theme.textTheme;
    final ColorScheme colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: _headerHeight,
              child: Row(
                children: [
                  Text('接受度', style: textTheme.titleMedium)
                ]
              )
            ),
            const SizedBox(height: Spacing.sm),
            if (rows.isEmpty)
              Text('目前沒有可以評分的貓', style: textTheme.bodyLarge?.copyWith(color: colorScheme.onSurfaceVariant))
            else
              for (int i = 0; i < rows.length; i++) ...[
                if (i > 0) const SizedBox(height: Spacing.lg),
                _CatAcceptanceGroup(
                  row: rows[i],
                  acceptanceOptions: acceptanceOptions,
                  isEnabled: isEnabled,
                  onAcceptanceSelected: onAcceptanceSelected,
                  onNoteSubmitted: onNoteSubmitted
                )
              ]
          ]
        )
      )
    );
  }
}

class _CatAcceptanceGroup extends StatelessWidget {
  const _CatAcceptanceGroup({
    required this.row,
    required this.acceptanceOptions,
    required this.isEnabled,
    required this.onAcceptanceSelected,
    required this.onNoteSubmitted
  });

  final CatAcceptanceData row;
  final List<String> acceptanceOptions;
  final bool isEnabled;
  final void Function(int catID, String? acceptanceOptText) onAcceptanceSelected;
  final void Function(int catID, String note) onNoteSubmitted;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextTheme textTheme = theme.textTheme;
    final ColorScheme colorScheme = theme.colorScheme;
    final Cat cat = row.cat;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildName(textTheme, colorScheme),
        const SizedBox(height: Spacing.sm),
        OptionChipGroup(
          options: acceptanceOptions,
          selected: row.acceptanceOptText,
          onSelected: isEnabled ? (text) => onAcceptanceSelected(cat.catID, text) : null
        ),
        const SizedBox(height: Spacing.sm),
        _buildNoteRow(context, textTheme, colorScheme)
      ]
    );
  }

  // 貓名完整顯示，太長時換行；已封存的 inventory_2 接在最後一個字後面，和貓名的最後一行垂直置中
  Widget _buildName(TextTheme textTheme, ColorScheme colorScheme) {
    final Cat cat = row.cat;

    return Text.rich(
      TextSpan(
        text: cat.name,
        children: [
          if (cat.isArchived)
            // 間隔與圖示放在同一個 WidgetSpan，不會拆到兩行。
            // 剛好在換行的地方時，下一行的開頭會多出這段間隔
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: Spacing.sm),
                // 狀態圖示，不是按鈕（元件規格「貓咪卡片」）
                child: Icon(
                  Icons.inventory_2,
                  size: _archivedIconSize,
                  color: colorScheme.onSurfaceVariant,
                  semanticLabel: '已封存'
                )
              )
            )
        ]
      ),
      style: textTheme.titleMedium?.copyWith(color: colorScheme.onSurface)
    );
  }

  // 整列可點，包括標籤、edit 與備註文字；停用時整列變淡，和選項晶片一致
  Widget _buildNoteRow(BuildContext context, TextTheme textTheme, ColorScheme colorScheme) {
    final Cat cat = row.cat;
    final String? note = row.note;
    final VoidCallback? onTap = isEnabled ? () => _openNoteDialog(context) : null;

    final Widget noteRow = Semantics(
      // 自成一個節點；不設定的話，沒有衝突時會和貓名等文字併進 Card 的節點
      container: true,
      button: true,
      enabled: isEnabled,
      // 標籤「備註」與「—」不唸；沒有備註時接上「沒有備註」，和內容沒被唸出來區分
      label: '編輯${cat.name}的備註\n${note ?? '沒有備註'}',
      // excludeSemantics 也會排除 InkWell 的點擊動作，所以在這裡另外提供
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _noteRowMinHeight),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text('備註', style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant)),
                  const SizedBox(width: Spacing.xs),
                  Icon(Icons.edit, size: _editIconSize, color: colorScheme.onSurfaceVariant)
                ]
              ),
              Text(note ?? '—', style: textTheme.bodyLarge?.copyWith(color: colorScheme.onSurface))
            ]
          )
        )
      )
    );

    return isEnabled ? noteRow : Opacity(opacity: Opacities.disabled, child: noteRow);
  }

  Future<void> _openNoteDialog(BuildContext context) async {
    final Cat cat = row.cat;
    final String? note = await showAcceptanceNoteDialog(context, catName: cat.name, note: row.note);
    if (note == null || !context.mounted) return;

    onNoteSubmitted(cat.catID, note);
  }
}
