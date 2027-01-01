import 'package:flutter/material.dart';

// 輸入框的行數（「元件規格」的「接受度備註對話框」）
const int _minLines = 1;
const int _maxLines = 5;

// 按「確定」回傳輸入的內容，沒有修改也一樣回傳；按「取消」、返回鍵或點對話框外面時回傳 null
// 回傳原始文字，不去掉前後空白；去掉後是空字串時怎麼處理，由使用的一方決定
Future<String?> showAcceptanceNoteDialog(BuildContext context, {required String catName, required String? note}) {
  return showDialog<String>(
    context: context,
    builder: (context) => AcceptanceNoteDialog(catName: catName, note: note)
  );
}

class AcceptanceNoteDialog extends StatefulWidget {
  const AcceptanceNoteDialog({super.key, required this.catName, required this.note});

  final String catName;
  // 沒有備註時是 null，輸入框是空的
  final String? note;

  @override
  State<AcceptanceNoteDialog> createState() => _AcceptanceNoteDialogState();
}

class _AcceptanceNoteDialogState extends State<AcceptanceNoteDialog> {
  late final TextEditingController _controller;
  // 輸入框捲軸用，捲軸與輸入框共用
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    // 游標放在文字最後
    final String note = widget.note ?? '';
    _controller = TextEditingController.fromValue(
      TextEditingValue(text: note, selection: TextSelection.collapsed(offset: note.length))
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String title = '${widget.catName}的備註';

    // 高度不夠時（鍵盤跳出、貓名很長、字型放大），標題與輸入框一起捲動，按鈕固定在下方
    return AlertDialog(
      scrollable: true,
      title: Text(title),
      // TextField 沒有設定無障礙標籤的參數，所以在外層加上標籤。
      // AlertDialog 把內容包在 container、explicitChildNodes 的 Semantics 裡，內容會自成節點，不會併到標題；
      // 這裡和 TextField 之間沒有其他邊界，標籤與輸入框的設定會合併成同一個節點
      // 超過 5 行時在框內捲動，右側持續顯示捲軸（「元件規格」的「輸入框」）。
      // 捲軸放在 Semantics 外面，不在標籤與輸入框之間多一層；
      // 捲軸只跟著輸入框自己的 controller，外層 AlertDialog 的捲動是另一個捲動位置
      content: Scrollbar(
        controller: _scrollController,
        thumbVisibility: true,
        child: Semantics(
          label: title,
          child: TextField(
            controller: _controller,
            scrollController: _scrollController,
            autofocus: true,
            keyboardType: TextInputType.multiline,
            minLines: _minLines,
            maxLines: _maxLines
          )
        )
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消')
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('確定')
        )
      ]
    );
  }
}
