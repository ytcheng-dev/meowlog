import 'package:flutter/material.dart';

import '../styles/layout_css.dart';

// 點對話框外面、按返回鍵或返回手勢都不會關閉；由開啟它的畫面在同步結束時以 Navigator.pop 關閉
Future<void> showSyncingDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => const SyncingDialog()
  );
}

class SyncingDialog extends StatelessWidget {
  const SyncingDialog({super.key});

  static const double _indicatorSize = 24;

  @override
  Widget build(BuildContext context) {
    // PopScope 只擋返回鍵與返回手勢，不影響畫面呼叫 Navigator.pop
    return const PopScope(
      canPop: false,
      // 沒有標題時，AlertDialog 預設的內容上方內距只有 16dp，改成四邊都是 xl（24dp）
      child: AlertDialog(
        contentPadding: EdgeInsets.all(Spacing.xl),
        content: Row(
          children: [
            SizedBox.square(
              dimension: _indicatorSize,
              child: CircularProgressIndicator()
            ),
            SizedBox(width: Spacing.lg),
            Text('同步中')
          ]
        )
      )
    );
  }
}
