import 'package:flutter/material.dart';

// 依圖檔實測：default_headshot.png 剪影底部的透明留白為 35/500px
const double _headshotBottomPaddingRatio = 0.07;

class CatAvatar extends StatelessWidget {
  const CatAvatar({super.key, required this.diameter});

  final double diameter;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return CircleAvatar(
      radius: diameter / 2,
      backgroundColor: colorScheme.secondaryContainer,
      child: ClipOval(
        child: Transform.translate(
          offset: Offset(0, diameter * _headshotBottomPaddingRatio),
          child: Image.asset(
            'assets/images/default_headshot.png',
            width: diameter,
            height: diameter,
            color: colorScheme.primary
          )
        )
      )
    );
  }
}
