import 'package:flutter/material.dart';

import '../models/cat.dart';
import '../styles/layout_css.dart';
import './cat_avatar.dart';

const double _avatarDiameter = 72;

// 貓名一行的高度固定，不受字型影響（中文、英文、emoji 的行高不同）；
// 卡片的 Text 與 height() 共用
StrutStyle _nameStrut(TextStyle nameStyle) {
  return StrutStyle.fromTextStyle(nameStyle, forceStrutHeight: true);
}

class CatSummaryCard extends StatelessWidget {
  const CatSummaryCard({super.key, required this.cat, required this.onTap});

  final Cat cat;
  final VoidCallback onTap;

  // 卡片的高度：內距＋頭像＋間隔＋一行貓名；
  // 總覽的格狀排列以這個高度讓新增卡片與貓咪卡片同高（元件規格「貓咪卡片」）
  static double height(BuildContext context) {
    final TextStyle nameStyle = Theme.of(context).textTheme.titleMedium ?? const TextStyle();
    final TextPainter painter = TextPainter(
      text: TextSpan(text: '貓', style: nameStyle),
      strutStyle: _nameStrut(nameStyle),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1
    )..layout();
    final double nameHeight = painter.height;
    painter.dispose();

    return Spacing.lg * 2 + _avatarDiameter + Spacing.sm + nameHeight;
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextStyle nameStyle = Theme.of(context).textTheme.titleMedium ?? const TextStyle();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(Spacing.lg),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CatAvatar(diameter: _avatarDiameter),
                    const SizedBox(height: Spacing.sm),
                    Text(
                      cat.name,
                      style: nameStyle,
                      strutStyle: _nameStrut(nameStyle),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis
                    )
                  ]
                )
              )
            ),
            // 已封存的狀態圖示，不是按鈕（元件規格「貓咪卡片」）
            if (cat.isArchived)
              Positioned(
                top: Spacing.sm,
                right: Spacing.sm,
                child: Icon(
                  Icons.inventory_2,
                  size: 20,
                  color: colorScheme.onSurfaceVariant,
                  semanticLabel: '已封存'
                )
              )
          ]
        )
      )
    );
  }
}
