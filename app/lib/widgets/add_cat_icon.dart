import 'package:flutter/material.dart';

// 以直徑 80dp 為基準的比例（元件規格「新增卡片」、貓咪總覽畫面文件第 4 段）
const double _petsIconRatio = 0.5;
const double _badgeRatio = 0.25;
const double _addIconRatio = 0.175;
// 徽章右下角距圓形右緣、下緣的距離（依截圖實測）
const double _badgeOffsetRatio = 0.2;

class AddCatIcon extends StatelessWidget {
  const AddCatIcon({super.key, required this.diameter});

  final double diameter;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final double badgeDiameter = diameter * _badgeRatio;
    final double badgeOffset = diameter * _badgeOffsetRatio;

    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(color: colorScheme.primary, shape: BoxShape.circle),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.pets, size: diameter * _petsIconRatio, color: colorScheme.onPrimary),
          Positioned(
            right: badgeOffset,
            bottom: badgeOffset,
            child: Container(
              width: badgeDiameter,
              height: badgeDiameter,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: colorScheme.onPrimary, shape: BoxShape.circle),
              child: Icon(Icons.add, size: diameter * _addIconRatio, color: colorScheme.primary)
            )
          )
        ]
      )
    );
  }
}
