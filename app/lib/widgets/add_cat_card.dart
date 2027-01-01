import 'package:flutter/material.dart';

import '../styles/layout_css.dart';
import './add_cat_icon.dart';

class AddCatCard extends StatelessWidget {
  const AddCatCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Card.outlined：elevation 0、1dp outlineVariant 外框、底色同頁面背景（元件規格「新增卡片」）
    return Tooltip(
      message: '新增貓咪',
      child: Card.outlined(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: const Padding(
            padding: EdgeInsets.all(Spacing.lg),
            child: Center(
              child: AddCatIcon(diameter: 72)
            )
          )
        )
      )
    );
  }
}
