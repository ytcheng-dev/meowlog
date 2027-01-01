import 'package:flutter/material.dart';

const Color _colorSeed = Color(0xFF6B8BA4);

final ThemeData lightTheme = _getThemeData(Brightness.light),
                darkTheme = _getThemeData(Brightness.dark);

ColorScheme _getColorScheme(Brightness brightness) {
  return ColorScheme.fromSeed(
      seedColor: _colorSeed,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity
  );
}

ThemeData _getThemeData(Brightness brightness) {
  final ColorScheme colorScheme = _getColorScheme(brightness);

  final ThemeData theme = ThemeData(
    colorScheme: colorScheme,
    textTheme: const TextTheme(
      titleLarge: TextStyle(fontWeight: FontWeight.w500),
      titleMedium: TextStyle(fontSize: 18),
      headlineSmall: TextStyle(fontWeight: FontWeight.w500),
      bodyMedium: TextStyle(fontSize: 16),
      labelLarge: TextStyle(fontSize: 16),
      bodySmall: TextStyle(fontSize: 14),
      labelMedium: TextStyle(fontSize: 14)
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48)
      )
    ),
    cardTheme: CardThemeData(
      margin: EdgeInsets.zero,
      shape: brightness == Brightness.dark
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(CornerRadius.md),
              side: BorderSide(color: colorScheme.outlineVariant)
            )
          : null
    ),
    // Material 3 的外框預設為 outline 色
    inputDecorationTheme: const InputDecorationThemeData(
      border: OutlineInputBorder()
    ),
    // Material 3 預設的右側內距是 24dp，改成左右都是 lg（16dp）
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: Spacing.lg)
    )
  );

  // dialogTheme 需要合併後的 textTheme（含預設字級），所以在建立 ThemeData 之後以 copyWith 加上
  return theme.copyWith(
    dialogTheme: DialogThemeData(
      titleTextStyle: theme.textTheme.titleLarge?.copyWith(color: colorScheme.onSurface),
      contentTextStyle: theme.textTheme.bodyLarge?.copyWith(color: colorScheme.onSurfaceVariant)
    )
  );
}

abstract final class Spacing {
  static const double xs = 4,
                      sm = 8,
                      md = 12,
                      lg = 16,
                      xl = 24,
                      xxl = 32;
}

abstract final class CornerRadius {
  static const double sm = 8,
                      md = 12;
}

// 停用時的不透明度，和 Material 3 停用元件的預設值相同（視覺規格第 3 段）。
// 類別名稱不用 Opacity，因為會和 Flutter 的 Opacity widget 同名
abstract final class Opacities {
  static const double disabled = 0.38;
}