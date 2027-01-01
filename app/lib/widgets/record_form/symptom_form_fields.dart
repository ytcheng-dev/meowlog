import 'package:flutter/material.dart';

import '../../constants/symptom_type.dart';
import '../../styles/layout_css.dart';
import '../option_chip_group.dart';

// 備註的行數（「元件規格」的「症狀欄位」）
const int _noteMinLines = 1;
const int _noteMaxLines = 5;

// 類型與備註的值由畫面保存：類型只透過 onSymptomTypeSelected 回報，備註的 controller 由畫面建立與釋放
// 備註捲軸用的 ScrollController 只在元件內部使用，由元件建立與釋放
class SymptomFormFields extends StatefulWidget {
  const SymptomFormFields({
    super.key,
    required this.symptomType,
    required this.onSymptomTypeSelected,
    required this.noteController
  });

  // 沒有選取時是 null
  final SymptomType? symptomType;
  // 點未選取的晶片傳入它的類型，點已選取的晶片傳入 null
  final ValueChanged<SymptomType?> onSymptomTypeSelected;
  final TextEditingController noteController;

  @override
  State<SymptomFormFields> createState() => _SymptomFormFieldsState();
}

class _SymptomFormFieldsState extends State<SymptomFormFields> {
  final ScrollController _noteScrollController = ScrollController();

  @override
  void dispose() {
    _noteScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final SymptomType? symptomType = widget.symptomType;

    // 和晶片有關的間距，都從晶片的可點範圍量起
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 和輸入框的外框對齊，不縮排
        Text('類型 *', style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant)),
        const SizedBox(height: Spacing.xs),
        OptionChipGroup(
          options: SymptomType.values.map(_symptomTypeText).toList(),
          selected: symptomType == null ? null : _symptomTypeText(symptomType),
          onSelected: (text) => widget.onSymptomTypeSelected(text == null ? null : _symptomTypeFromText(text))
        ),
        const SizedBox(height: Spacing.md),
        // 超過 5 行時在框內捲動，右側持續顯示捲軸（「元件規格」的「輸入框」）；捲軸與輸入框共用同一個 controller
        Scrollbar(
          controller: _noteScrollController,
          thumbVisibility: true,
          child: TextField(
            controller: widget.noteController,
            scrollController: _noteScrollController,
            // Enter 換行，最少 1 行、最多顯示 5 行，超過時在框內捲動，不限字數
            keyboardType: TextInputType.multiline,
            minLines: _noteMinLines,
            maxLines: _noteMaxLines,
            decoration: const InputDecoration(
              labelText: '備註',
              floatingLabelBehavior: FloatingLabelBehavior.always
            )
          )
        )
      ]
    );
  }
}

// 新增類型時，沒有補上對應會編譯錯誤
String _symptomTypeText(SymptomType symptomType) {
  return switch (symptomType) {
    SymptomType.vomiting => '嘔吐',
    SymptomType.other => '其他'
  };
}

// 晶片回報的文字一定來自 _symptomTypeText，所以一定找得到
SymptomType _symptomTypeFromText(String text) {
  return SymptomType.values.firstWhere((symptomType) => _symptomTypeText(symptomType) == text);
}
