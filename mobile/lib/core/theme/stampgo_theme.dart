import 'package:flutter/material.dart';

import 'stampgo_tokens.dart';

/// Builds the StampGo Material 3 [ThemeData] using semantic tokens only.
ThemeData buildStampGoTheme() {
  const tokens = StampGoSemanticColors.light;

  final colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: tokens.accent,
    onPrimary: tokens.inkOnAccent,
    secondary: tokens.inkPrimary,
    onSecondary: tokens.inkOnAccent,
    error: tokens.verdictInvalid,
    onError: tokens.inkOnAccent,
    surface: tokens.surfaceBg,
    onSurface: tokens.inkPrimary,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: tokens.surfaceBg,
    extensions: const [tokens],
    appBarTheme: AppBarTheme(
      backgroundColor: tokens.inkPrimary,
      foregroundColor: tokens.inkOnAccent,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: tokens.surfaceCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(StampGoMetrics.cardRadius),
        side: BorderSide(color: tokens.borderControl),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(
          StampGoMetrics.minTouchTarget,
          StampGoMetrics.minTouchTarget,
        ),
        backgroundColor: tokens.accent,
        foregroundColor: tokens.inkOnAccent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(
          StampGoMetrics.minTouchTarget,
          StampGoMetrics.minTouchTarget,
        ),
        foregroundColor: tokens.inkPrimary,
        side: BorderSide(color: tokens.borderControl, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(
          StampGoMetrics.minTouchTarget,
          StampGoMetrics.minTouchTarget,
        ),
      ),
    ),
  );
}
