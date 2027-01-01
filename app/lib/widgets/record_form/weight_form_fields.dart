import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// 只能輸入數字與一個小數點，小數點後最多兩位；整數部分不限制位數，「.5」「5.」「05」可以輸入
// （「元件規格」的「體重欄位」）
final RegExp _weightPattern = RegExp(r'^\d*\.?\d{0,2}$');

// 重量的值由畫面保存：controller 與 focusNode 由畫面建立與釋放
class WeightFormFields extends StatelessWidget {
  const WeightFormFields({
    super.key,
    required this.weightController,
    this.weightFocusNode
  });

  // 內容是輸入的原始文字，換算成公克由畫面處理
  final TextEditingController weightController;
  // 儲存前的檢查沒有通過時，畫面用它把游標移到重量欄位
  final FocusNode? weightFocusNode;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // 開啟表單時不自動取得焦點
    return TextField(
      controller: weightController,
      focusNode: weightFocusNode,
      // 數字鍵盤，有小數點、沒有正負號
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [_weightInputFormatter],
      // 正常的輸入很短，單行不換行，不套用「輸入框」的太長時換行
      maxLines: 1,
      decoration: InputDecoration(
        labelText: '重量 *',
        floatingLabelBehavior: FloatingLabelBehavior.always,
        // 標籤一律浮起時，單位在欄位是空的時候也顯示
        suffixText: '公斤',
        suffixStyle: textTheme.bodyLarge?.copyWith(color: colorScheme.onSurfaceVariant)
      )
    );
  }
}

// 整段文字符合才接受，不符合時維持原本的內容。
// 不用 FilteringTextInputFormatter.allow，因為它逐段過濾字元，無法限制小數點的個數與小數位數
final TextInputFormatter _weightInputFormatter = TextInputFormatter.withFunction(
  (oldValue, newValue) => _weightPattern.hasMatch(newValue.text) ? newValue : oldValue
);
