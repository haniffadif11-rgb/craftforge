import 'package:flutter/material.dart';

enum AppDisplayMode { oled, light }

enum AppAccentStyle { mono, emerald }

class CfPalette {
  final bool isLight;
  final AppAccentStyle style;

  const CfPalette({required this.isLight, required this.style});

  bool get isEmerald => style == AppAccentStyle.emerald;

  Color get bg => isLight ? const Color(0xFFF2F2F7) : const Color(0xFF000000);
  Color get card => isLight ? const Color(0xFFFFFFFF) : const Color(0xFF121214);
  Color get card2 =>
      isLight ? const Color(0xFFE5E5EA) : const Color(0xFF1C1C1F);
  Color get line => isLight
      ? const Color(0x213C3C43)
      : const Color(0x18FFFFFF);
  Color get lineStrong => isLight
      ? const Color(0x383C3C43)
      : const Color(0x2EFFFFFF);

  Color get fg => isLight ? const Color(0xFF111113) : const Color(0xFFF5F5F7);
  Color get fg2 => isLight ? const Color(0xFF52525B) : const Color(0xFFA1A1AA);
  Color get fg3 => isLight ? const Color(0xFF8E8E93) : const Color(0xFF71717A);

  Color get accent {
    if (isEmerald) return const Color(0xFF16A34A);
    return isLight ? const Color(0xFF111113) : const Color(0xFFFFFFFF);
  }

  Color get onAccent {
    if (isEmerald) return const Color(0xFFFFFFFF);
    return isLight ? const Color(0xFFFFFFFF) : const Color(0xFF0A0A0C);
  }

  Color get accentSoft => accent.withValues(alpha: isLight ? 0.12 : 0.15);
  Color get accentBorder => accent.withValues(alpha: isLight ? 0.30 : 0.36);

  Color get danger =>
      isLight ? const Color(0xFFFF3B30) : const Color(0xFFFF453A);

  Color get bedrockBg =>
      isLight ? const Color(0x1F16A34A) : const Color(0xD60C2016);
  Color get bedrockFg =>
      isLight ? const Color(0xFF15803D) : const Color(0xFF6EE7B7);
  Color get bedrockBorder =>
      isLight ? const Color(0x4D16A34A) : const Color(0x5C34D399);

  Color get javaBg =>
      isLight ? const Color(0x1FD97706) : const Color(0xD6261A0A);
  Color get javaFg =>
      isLight ? const Color(0xFFB45309) : const Color(0xFFFCD34D);
  Color get javaBorder =>
      isLight ? const Color(0x4DD97706) : const Color(0x5CFBBF24);

  Color get dockTint =>
      isLight ? const Color(0xCCF2F2F7) : const Color(0xCC18181B);
  Color get dockBorder =>
      isLight ? const Color(0xEFFFFFFF) : const Color(0x38FFFFFF);
  Color get dockPill => isEmerald
      ? const Color(0xFF16A34A).withValues(alpha: isLight ? 0.22 : 0.38)
      : (isLight ? const Color(0x1A111113) : const Color(0x2EFFFFFF));

  ThemeData toThemeData() {
    final brightness = isLight ? Brightness.light : Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: accent,
        onPrimary: onAccent,
        secondary: accent,
        onSecondary: onAccent,
        error: danger,
        onError: Colors.white,
        surface: card,
        onSurface: fg,
      ),
      dividerColor: line,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: fg,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: card,
        contentTextStyle: TextStyle(color: fg, fontWeight: FontWeight.w600),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: lineStrong),
        ),
      ),
    );
  }
}

class CfCurves {
  CfCurves._();
  static const Curve springOut = Cubic(0.22, 1.24, 0.36, 1.0);
  static const Curve smoothOut = Cubic(0.22, 1.0, 0.36, 1.0);
}
