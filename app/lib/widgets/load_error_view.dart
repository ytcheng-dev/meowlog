import 'package:flutter/material.dart';

import '../styles/layout_css.dart';

class LoadErrorView extends StatelessWidget {
  const LoadErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '讀取失敗',
            style: textTheme.bodyLarge?.copyWith(color: colorScheme.onSurfaceVariant)
          ),
          const SizedBox(height: Spacing.md),
          OutlinedButton(
            onPressed: onRetry,
            child: const Text('重試')
          )
        ]
      )
    );
  }
}
