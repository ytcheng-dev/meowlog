import 'package:flutter/material.dart';

import '../shared/format_util.dart';
import '../styles/layout_css.dart';

enum SyncChoice { cloud, local }

// 按「確定」回傳選取的那一張；按「取消」、點對話框外面或按返回鍵時回傳 null
// 時間由元件轉成文字，格式與「尚未修改」見「元件規格」的「同步確認對話框」
Future<SyncChoice?> showSyncChoiceDialog(
  BuildContext context, {
  required DateTime cloudUploadedAt,
  required int cloudCatCount,
  required DateTime? localModifiedAt,
  required int localCatCount
}) {
  return showDialog<SyncChoice>(
    context: context,
    builder: (context) => SyncChoiceDialog(
      cloudUploadedAt: cloudUploadedAt,
      cloudCatCount: cloudCatCount,
      localModifiedAt: localModifiedAt,
      localCatCount: localCatCount
    )
  );
}

class SyncChoiceDialog extends StatefulWidget {
  const SyncChoiceDialog({
    super.key,
    required this.cloudUploadedAt,
    required this.cloudCatCount,
    required this.localModifiedAt,
    required this.localCatCount
  });

  final DateTime cloudUploadedAt;
  final int cloudCatCount;
  final DateTime? localModifiedAt;
  final int localCatCount;

  @override
  State<SyncChoiceDialog> createState() => _SyncChoiceDialogState();
}

class _SyncChoiceDialogState extends State<SyncChoiceDialog> {
  // 開啟時兩張都不選取
  SyncChoice? _selected;

  @override
  Widget build(BuildContext context) {
    final SyncChoice? selected = _selected;

    // 字型放大時兩張卡片可能超出畫面，所以內容可以捲動
    return AlertDialog(
      scrollable: true,
      title: const Text('要使用哪一份資料？'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '這支手機和雲端備份的資料不同。請選擇要保留的一份，另一份會被覆蓋，'),
                TextSpan(text: '無法復原', style: TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(text: '。')
              ]
            )
          ),
          const SizedBox(height: Spacing.lg),
          _SyncChoiceCard(
            title: '雲端備份',
            timeLabel: '上傳時間',
            time: formatDateTime(widget.cloudUploadedAt),
            catCount: widget.cloudCatCount,
            isSelected: selected == SyncChoice.cloud,
            onTap: () => setState(() => _selected = SyncChoice.cloud)
          ),
          const SizedBox(height: Spacing.md),
          _SyncChoiceCard(
            title: '這支手機',
            timeLabel: '最後修改',
            time: _formatLocalModifiedAt(widget.localModifiedAt),
            catCount: widget.localCatCount,
            isSelected: selected == SyncChoice.local,
            onTap: () => setState(() => _selected = SyncChoice.local)
          )
        ]
      ),
      // 和按鈕的間隔 xl（24dp）是 AlertDialog 預設的內容下方內距
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消')
        ),
        TextButton(
          onPressed: selected == null ? null : () => Navigator.pop(context, selected),
          child: const Text('確定')
        )
      ]
    );
  }

  // 這支手機沒有修改過任何資料時，時間是 null
  String _formatLocalModifiedAt(DateTime? localModifiedAt) {
    return localModifiedAt == null ? '尚未修改' : formatDateTime(localModifiedAt);
  }
}

class _SyncChoiceCard extends StatelessWidget {
  const _SyncChoiceCard({
    required this.title,
    required this.timeLabel,
    required this.time,
    required this.catCount,
    required this.isSelected,
    required this.onTap
  });

  static const double _selectedBorderWidth = 2;
  static const double _unselectedBorderWidth = 1;

  final String title;
  final String timeLabel;
  final String time;
  final int catCount;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final TextStyle? valueStyle = textTheme.bodyLarge?.copyWith(color: colorScheme.onSurface);

    final double borderWidth = isSelected ? _selectedBorderWidth : _unselectedBorderWidth;
    final ShapeBorder shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(CornerRadius.md),
      side: BorderSide(color: isSelected ? colorScheme.primary : colorScheme.outline, width: borderWidth)
    );

    // 單選項目，並說明是否已選取；container 讓整張卡片的文字與狀態合成一個語意節點
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        // Ink 會把外框的寬度加進內距，未選取時外框細 1dp，內距就多留 1dp，選取前後內容不位移
        child: Ink(
          decoration: ShapeDecoration(color: isSelected ? colorScheme.secondaryContainer : null, shape: shape),
          padding: EdgeInsets.all(Spacing.lg + _selectedBorderWidth - borderWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant
                  ),
                  const SizedBox(width: Spacing.md),
                  Text(title, style: valueStyle?.copyWith(fontWeight: FontWeight.w700))
                ]
              ),
              const SizedBox(height: Spacing.sm),
              Text(timeLabel, style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant)),
              Text(time, style: valueStyle),
              Text('貓 $catCount 隻', style: valueStyle)
            ]
          )
        )
      )
    );
  }
}
