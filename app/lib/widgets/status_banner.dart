import 'package:flutter/material.dart';

import '../styles/layout_css.dart';

class StatusBanner extends StatelessWidget {
  const StatusBanner({super.key, required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(Spacing.lg),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(CornerRadius.md)
      ),
      child: Row(
        children: [
          Icon(icon, color: colorScheme.onSecondaryContainer),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodyLarge?.copyWith(color: colorScheme.onSecondaryContainer)
            )
          )
        ]
      )
    );
  }
}
