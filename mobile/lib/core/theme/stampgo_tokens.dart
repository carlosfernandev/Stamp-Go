import 'package:flutter/material.dart';

/// Pure brand palette from `docs/wireframes/Tecnología-Ciruela-Gris-Hielo/HEX.txt`.
class StampGoBrandPalette {
  const StampGoBrandPalette._();

  static const Color plumDark = Color(0xFF2F0C24);
  static const Color plum = Color(0xFF592046);
  static const Color iceGray = Color(0xFFBFC6CF);
  static const Color ice = Color(0xFFE9EDF2);
  static const Color white = Color(0xFFFFFFFF);
}

/// Ergonomic spacing and touch target constants (`RNF05`).
class StampGoMetrics {
  const StampGoMetrics._();

  static const double minTouchTarget = 48.0;
  static const double minActionGap = 8.0;
  static const double pagePadding = 16.0;
  static const double cardRadius = 14.0;
}

/// Semantic color tokens consumed by all screens (`mobile-ui-design`).
@immutable
class StampGoSemanticColors extends ThemeExtension<StampGoSemanticColors> {
  const StampGoSemanticColors({
    required this.surfaceBg,
    required this.surfaceCard,
    required this.surfaceElevated,
    required this.surfaceQrSafe,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.inkMuted,
    required this.inkOnAccent,
    required this.borderControl,
    required this.accent,
    required this.statusOnline,
    required this.statusOffline,
    required this.statusRemoteDown,
    required this.statusPendingSync,
    required this.verdictValid,
    required this.verdictDuplicate,
    required this.verdictInvalid,
  });

  final Color surfaceBg;
  final Color surfaceCard;
  final Color surfaceElevated;
  final Color surfaceQrSafe;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color inkMuted;
  final Color inkOnAccent;
  final Color borderControl;
  final Color accent;
  final Color statusOnline;
  final Color statusOffline;
  final Color statusRemoteDown;
  final Color statusPendingSync;
  final Color verdictValid;
  final Color verdictDuplicate;
  final Color verdictInvalid;

  static const StampGoSemanticColors light = StampGoSemanticColors(
    surfaceBg: StampGoBrandPalette.ice,
    surfaceCard: StampGoBrandPalette.white,
    surfaceElevated: StampGoBrandPalette.white,
    surfaceQrSafe: StampGoBrandPalette.white,
    inkPrimary: StampGoBrandPalette.plumDark,
    inkSecondary: StampGoBrandPalette.plum,
    inkMuted: StampGoBrandPalette.plum,
    inkOnAccent: StampGoBrandPalette.white,
    borderControl: StampGoBrandPalette.iceGray,
    accent: StampGoBrandPalette.plum,
    statusOnline: StampGoBrandPalette.plum,
    statusOffline: StampGoBrandPalette.plumDark,
    statusRemoteDown: StampGoBrandPalette.plumDark,
    statusPendingSync: StampGoBrandPalette.plum,
    verdictValid: StampGoBrandPalette.plum,
    verdictDuplicate: StampGoBrandPalette.plumDark,
    verdictInvalid: StampGoBrandPalette.plumDark,
  );

  @override
  StampGoSemanticColors copyWith({
    Color? surfaceBg,
    Color? surfaceCard,
    Color? surfaceElevated,
    Color? surfaceQrSafe,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? inkMuted,
    Color? inkOnAccent,
    Color? borderControl,
    Color? accent,
    Color? statusOnline,
    Color? statusOffline,
    Color? statusRemoteDown,
    Color? statusPendingSync,
    Color? verdictValid,
    Color? verdictDuplicate,
    Color? verdictInvalid,
  }) {
    return StampGoSemanticColors(
      surfaceBg: surfaceBg ?? this.surfaceBg,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceQrSafe: surfaceQrSafe ?? this.surfaceQrSafe,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
      inkOnAccent: inkOnAccent ?? this.inkOnAccent,
      borderControl: borderControl ?? this.borderControl,
      accent: accent ?? this.accent,
      statusOnline: statusOnline ?? this.statusOnline,
      statusOffline: statusOffline ?? this.statusOffline,
      statusRemoteDown: statusRemoteDown ?? this.statusRemoteDown,
      statusPendingSync: statusPendingSync ?? this.statusPendingSync,
      verdictValid: verdictValid ?? this.verdictValid,
      verdictDuplicate: verdictDuplicate ?? this.verdictDuplicate,
      verdictInvalid: verdictInvalid ?? this.verdictInvalid,
    );
  }

  @override
  StampGoSemanticColors lerp(
    covariant ThemeExtension<StampGoSemanticColors>? other,
    double t,
  ) {
    if (other is! StampGoSemanticColors) return this;
    return StampGoSemanticColors(
      surfaceBg: Color.lerp(surfaceBg, other.surfaceBg, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceQrSafe: Color.lerp(surfaceQrSafe, other.surfaceQrSafe, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      inkOnAccent: Color.lerp(inkOnAccent, other.inkOnAccent, t)!,
      borderControl: Color.lerp(borderControl, other.borderControl, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      statusOnline: Color.lerp(statusOnline, other.statusOnline, t)!,
      statusOffline: Color.lerp(statusOffline, other.statusOffline, t)!,
      statusRemoteDown: Color.lerp(statusRemoteDown, other.statusRemoteDown, t)!,
      statusPendingSync:
          Color.lerp(statusPendingSync, other.statusPendingSync, t)!,
      verdictValid: Color.lerp(verdictValid, other.verdictValid, t)!,
      verdictDuplicate: Color.lerp(verdictDuplicate, other.verdictDuplicate, t)!,
      verdictInvalid: Color.lerp(verdictInvalid, other.verdictInvalid, t)!,
    );
  }
}

extension StampGoThemeContext on BuildContext {
  StampGoSemanticColors get tokens =>
      Theme.of(this).extension<StampGoSemanticColors>() ??
      StampGoSemanticColors.light;
}
