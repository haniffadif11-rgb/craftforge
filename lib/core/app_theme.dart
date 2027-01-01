import 'package:flutter/material.dart';

enum AppDisplayMode { oled, light }

enum AppAccentStyle { mono, emerald }

/// Exact color tokens copied verbatim from `craftforge_try.html`.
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
      ? const Color(0x213C3C43) // rgba(60,60,67,0.13)
      : const Color(0x17FFFFFF); // rgba(255,255,255,0.09)
  Color get lineStrong => isLight
      ? const Color(0x383C3C43) // rgba(60,60,67,0.22)
      : const Color(0x2EFFFFFF); // rgba(255,255,255,0.18)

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

  Color get accentSoft => accent.withValues(
        alpha: isEmerald ? (isLight ? 0.12 : 0.15) : (isLight ? 0.08 : 0.11),
      );
  Color get accentBorder => accent.withValues(
        alpha: isEmerald ? (isLight ? 0.32 : 0.36) : (isLight ? 0.18 : 0.22),
      );

  Color get danger =>
      isLight ? const Color(0xFFFF3B30) : const Color(0xFFFF453A);

  // Edition badge colors matching `.b-bed` and `.b-jav` verbatim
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

  // Liquid Glass dock tokens — crisp frosted refraction in BOTH Dark OLED & Light Mode
  LinearGradient get dockGradient => isLight
      ? const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xB8FFFFFF), Color(0x9CE2E2EA)],
        )
      : const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xB8242428), Color(0xD60E0E11)],
        );

  Color get dockBorder => isLight
      ? const Color(0x28111113) // crisp glass edge visible over light page
      : const Color(0x38FFFFFF);

  LinearGradient get dockPillGradient {
    if (isEmerald) {
      return isLight
          ? const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x4A16A34A), Color(0x2916A34A)],
            )
          : const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x7016A34A), Color(0x4216A34A)],
            );
    }
    return isLight
        ? const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xF0FFFFFF), Color(0xD1EAEAF2)],
          )
        : const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x33FFFFFF), Color(0x1CFFFFFF)],
          );
  }

  Color get dockActive =>
      isLight ? const Color(0xFF111113) : const Color(0xFFFFFFFF);
  Color get dockInactive => isLight
      ? const Color(0x9E3C3C43) // rgba(60,60,67,0.62)
      : const Color(0x9ED4D4D8); // rgba(212,212,216,0.62)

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
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 86),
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
