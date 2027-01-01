import 'package:flutter/material.dart';

import './add_cat_icon.dart';

class AddCatButton extends StatelessWidget {
  const AddCatButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    // 漣漪畫在 Material 上，會被 AddCatIcon 的實心圓蓋住；
    // 所以把可點擊的透明層疊在圖案上方
    return Tooltip(
      message: '新增貓咪',
      child: Stack(
        children: [
          const AddCatIcon(diameter: 80),
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onPressed
              )
            )
          )
        ]
      )
    );
  }
}
