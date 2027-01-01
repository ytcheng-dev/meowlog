import 'package:flutter/material.dart';

import '../../constants/record_type.dart';
import '../../styles/layout_css.dart';

// 尺寸見「元件規格」的「快速記錄選單」
const int _columnCount = 3;
const double _circleDiameter = 56;
const double _iconSize = 28;

// 點紀錄類型時回傳它；點選單外面、往下滑或按返回鍵時回傳 null
// 開啟紀錄表單由使用的一方處理
Future<RecordType?> showQuickRecordSheet(BuildContext context) {
  return showModalBottomSheet<RecordType>(
    context: context,
    showDragHandle: true,
    builder: (context) => const QuickRecordSheet()
  );
}

class QuickRecordSheet extends StatelessWidget {
  const QuickRecordSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final List<RecordType> recordTypes = RecordType.values;

    // 每列三欄等寬；不足三個時以空格補滿，讓已有的紀錄類型靠左，之後新增紀錄類型時不會位移
    final List<Widget> rows = [
      for (int start = 0; start < recordTypes.length; start += _columnCount)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int i = start; i < start + _columnCount; i++)
              Expanded(
                child: i < recordTypes.length
                    ? _RecordTypeButton(recordType: recordTypes[i])
                    : const SizedBox.shrink()
              )
          ]
        )
    ];

    // 列與列之間、下方內距量的是看得到的內容：
    // 每格上下各有 sm（8dp）內距，所以列與列之間不另外留間隔（8＋8＝lg），
    // 下方只留 lg（16dp），加上格子的 sm（8dp）是 xl（24dp）；再加上系統的底部安全區
    return Padding(
      padding: EdgeInsets.only(
        left: Spacing.lg,
        right: Spacing.lg,
        bottom: Spacing.lg + MediaQuery.paddingOf(context).bottom
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: rows
      )
    );
  }
}

class _RecordTypeButton extends StatelessWidget {
  const _RecordTypeButton({required this.recordType});

  final RecordType recordType;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final (String name, IconData icon) = _nameAndIcon(recordType);

    // 按鈕的標籤來自名稱的文字；container 讓每格自成一個語意節點
    return Semantics(
      container: true,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(CornerRadius.md),
        onTap: () => Navigator.pop(context, recordType),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: _circleDiameter,
                height: _circleDiameter,
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  shape: BoxShape.circle
                ),
                child: Icon(icon, size: _iconSize, color: colorScheme.onSecondaryContainer)
              ),
              const SizedBox(height: Spacing.sm),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelLarge?.copyWith(color: colorScheme.onSurface)
              )
            ]
          )
        )
      )
    );
  }
}

// 名稱與圖示見「視覺規格」的「固定使用的圖示」。
// 新增紀錄類型時，沒有補上對應會編譯錯誤
(String, IconData) _nameAndIcon(RecordType recordType) {
  return switch (recordType) {
    RecordType.symptom => ('症狀', Icons.sick),
    RecordType.weight => ('體重', Icons.monitor_weight)
  };
}
