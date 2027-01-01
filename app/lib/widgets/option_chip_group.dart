import 'package:flutter/material.dart';

import '../styles/layout_css.dart';

const double _selectedBorderWidth = 2;
const double _unselectedBorderWidth = 1;

// 單選、可以不選；選取的狀態由使用的一方保存，點晶片只透過 onSelected 回報
// onSelected 是 null 時停用
class OptionChipGroup extends StatelessWidget {
  const OptionChipGroup({
    super.key,
    required this.options,
    this.selected,
    this.onSelected
  });

  final List<String> options;
  final String? selected;
  // 點未選取的晶片傳入它的文字，點已選取的晶片傳入 null
  final ValueChanged<String?>? onSelected;

  @override
  Widget build(BuildContext context) {
    final String? selected = this.selected;
    // 傳入的值不在選項裡時（例如修改選項之後的舊紀錄），在最後多一個晶片放這段文字
    final List<String> chipTexts = [
      ...options,
      if (selected != null && !options.contains(selected)) selected
    ];

    final Widget group = Wrap(
      spacing: Spacing.sm,
      // 垂直不另外加間隔，由上下兩排各自 48dp 的可點擊區域撐出
      runSpacing: 0,
      children: [
        for (final String text in chipTexts)
          _OptionChip(
            text: text,
            isSelected: text == selected,
            onSelected: onSelected
          )
      ]
    );

    // 停用時整組變淡，選取的外觀不變
    return onSelected == null ? Opacity(opacity: Opacities.disabled, child: group) : group;
  }
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({
    required this.text,
    required this.isSelected,
    required this.onSelected
  });

  final String text;
  final bool isSelected;
  final ValueChanged<String?>? onSelected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ValueChanged<String?>? onSelected = this.onSelected;

    final double borderWidth = isSelected ? _selectedBorderWidth : _unselectedBorderWidth;
    // 晶片內容外面的 Ink 會把外框的寬度加進內距，未選取時外框細 1dp，labelPadding 就多留 1dp。
    // 不放在 padding，因為預設字型下 padding 的上下值會被晶片內部最低的 32dp 抵銷，未選取時會矮 2dp
    final double extraPadding = _selectedBorderWidth - borderWidth;

    // 單選項目，並說明是否已選取；和 ChoiceChip 自己的按鈕、啟用標示合成一個語意節點
    return MergeSemantics(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: isSelected,
        child: ChoiceChip(
          label: Text(text),
          selected: isSelected,
          // onSelected 是 null 時，ChoiceChip 進入停用狀態，不能點，無障礙標示為已停用
          onSelected: onSelected == null ? null : (_) => onSelected(isSelected ? null : text),
          // 勾選圖示會讓晶片變寬，同一排的晶片可能換行而位移
          showCheckmark: false,
          // 停用時，選取的晶片仍使用 selectedColor；未選取的晶片沒有指定底色，維持透明
          selectedColor: colorScheme.secondaryContainer,
          side: BorderSide(color: isSelected ? colorScheme.primary : colorScheme.outline, width: borderWidth),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(CornerRadius.sm)),
          labelStyle: textTheme.labelLarge?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: isSelected ? FontWeight.w700 : null
          ),
          padding: const EdgeInsets.all(Spacing.xs),
          labelPadding: EdgeInsets.symmetric(horizontal: Spacing.xs + extraPadding, vertical: extraPadding)
        )
      )
    );
  }
}
