import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../styles/layout_css.dart';

// 沒有傳入範圍時使用，等於不限制（「元件規格」的「日期對話框」）
final DateTime _defaultFirstDate = DateTime(1900, 1, 1);
final DateTime _defaultLastDate = DateTime(2100, 12, 31);

// 日期對話框的結果；按「取消」或點對話框外面時，showDateDialog 回傳 null（不改變）
sealed class DateDialogResult {}

// 按「清除」：欄位清成沒有值
final class DateDialogCleared extends DateDialogResult {}

// 按「確定」：選中的日期，只有日期部分
final class DateDialogPicked extends DateDialogResult {
  DateDialogPicked(this.date);

  final DateTime date;
}

Future<DateDialogResult?> showDateDialog(BuildContext context, {DateTime? initialDate, required bool isRequired, DateTime? firstDate, DateTime? lastDate, String? clearDisabledReason}) {
  return showDialog<DateDialogResult>(
    context: context,
    builder: (context) => DateDialog(initialDate: initialDate, isRequired: isRequired, firstDate: firstDate, lastDate: lastDate, clearDisabledReason: clearDisabledReason)
  );
}

class DateDialog extends StatefulWidget {
  const DateDialog({super.key, this.initialDate, required this.isRequired, this.firstDate, this.lastDate, this.clearDisabledReason});

  final DateTime? initialDate;
  final bool isRequired;
  final DateTime? firstDate;
  final DateTime? lastDate;
  // 「清除」停用的原因。null 表示可以清除（「元件規格」的「日期對話框」）
  final String? clearDisabledReason;

  @override
  State<DateDialog> createState() => _DateDialogState();
}

class _DateDialogState extends State<DateDialog> {
  late final DateTime _firstDate;
  late final DateTime _lastDate;
  // CalendarDatePicker 的 initialDate 改變時會重設顯示的月份，所以開啟時算好一次，不隨選取改變
  late final DateTime _initialDate;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _firstDate = DateUtils.dateOnly(widget.firstDate ?? _defaultFirstDate);
    _lastDate = DateUtils.dateOnly(widget.lastDate ?? _defaultLastDate);

    // 超出範圍時，改停在範圍內最接近的那一天，因為 CalendarDatePicker 開啟時停的日期必須在範圍內
    final DateTime initialDate = DateUtils.dateOnly(widget.initialDate ?? clock.now());
    _initialDate = initialDate.isBefore(_firstDate) ? _firstDate
        : initialDate.isAfter(_lastDate) ? _lastDate
        : initialDate;
    _selectedDate = _initialDate;
  }

  @override
  Widget build(BuildContext context) {
    // 選填、而且開啟時已經有日期，才有東西可以清除
    final bool showClear = !widget.isRequired && widget.initialDate != null;
    final String? clearDisabledReason = widget.clearDisabledReason;
    final ThemeData theme = Theme.of(context);

    return Dialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CalendarDatePicker(
            initialDate: _initialDate,
            firstDate: _firstDate,
            lastDate: _lastDate,
            onDateChanged: (date) => _selectedDate = date
          ),
          // 「清除」不顯示時，原因也不顯示，因為沒有東西可以對照
          if (showClear && clearDisabledReason != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
              child: Text(
                clearDisabledReason,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)
              )
            ),
          Padding(
            padding: const EdgeInsets.all(Spacing.sm),
            child: Row(
              children: [
                if (showClear)
                  TextButton(
                    onPressed: clearDisabledReason == null ? () => Navigator.pop(context, DateDialogCleared()) : null,
                    child: const Text('清除')
                  ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('取消')
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, DateDialogPicked(_selectedDate)),
                  child: const Text('確定')
                )
              ]
            )
          )
        ]
      )
    );
  }
}
