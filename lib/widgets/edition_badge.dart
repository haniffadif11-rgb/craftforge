import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/addon_models.dart';

/// Exact `.badge` styling from `craftforge_try.html` (rounded-6, crisp translucent overlay).
class EditionBadge extends StatelessWidget {
  final MinecraftEdition edition;
  final CfPalette palette;
  final bool compact;
  final bool onOverlay;

  const EditionBadge({
    super.key,
    required this.edition,
    required this.palette,
    this.compact = false,
    this.onOverlay = false,
  });

  @override
  Widget build(BuildContext context) {
    final isBedrock = edition == MinecraftEdition.bedrock;
    final bg = onOverlay
        ? (isBedrock ? const Color(0xD60C2016) : const Color(0xD6261A0A))
        : (isBedrock ? palette.bedrockBg : palette.javaBg);
    final fg = onOverlay
        ? (isBedrock ? const Color(0xFF6EE7B7) : const Color(0xFFFCD34D))
        : (isBedrock ? palette.bedrockFg : palette.javaFg);
    final border = onOverlay
        ? (isBedrock ? const Color(0x5C34D399) : const Color(0x5CFBBF24))
        : (isBedrock ? palette.bedrockBorder : palette.javaBorder);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2.5 : 3.5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border, width: 1),
      ),
      child: Text(
        edition.label,
        style: TextStyle(
          color: fg,
          fontSize: compact ? 9.2 : 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
          height: 1.0,
        ),
      ),
    );
  }
}

/// Exact `.b-meta` styling from `craftforge_try.html` (rounded-6, dark translucent pill).
class OverlayMetaPill extends StatelessWidget {
  final String text;
  final bool isLight;

  const OverlayMetaPill({
    super.key,
    required this.text,
    this.isLight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: const Color(0x8F000000),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0x33FFFFFF), width: 1),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFFE4E4E7),
          fontSize: 10,
          fontWeight: FontWeight.w600,
          height: 1.0,
        ),
      ),
    );
  }
}

/// Exact `.tag` chip from `craftforge_try.html` (rounded-6, card-2 fill).
class InfoTag extends StatelessWidget {
  final String text;
  final CfPalette palette;

  const InfoTag({
    super.key,
    required this.text,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: palette.card2,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: palette.fg2,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          height: 1.05,
        ),
      ),
    );
  }
}

/// Crisp vector Sun/Moon icon (never uses emoji glyphs).
class SunMoonIcon extends StatelessWidget {
  final bool showSun;
  final Color color;
  final double size;

  const SunMoonIcon({
    super.key,
    required this.showSun,
    required this.color,
    this.size = 17,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SunMoonPainter(showSun: showSun, color: color),
    );
  }
}

class _SunMoonPainter extends CustomPainter {
  final bool showSun;
  final Color color;

  const _SunMoonPainter({required this.showSun, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = Offset(s / 2, s / 2);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (showSun) {
      canvas.drawCircle(c, s * 0.2, stroke);
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4;
        final p1 = c + Offset(math.cos(angle), math.sin(angle)) * (s * 0.34);
        final p2 = c + Offset(math.cos(angle), math.sin(angle)) * (s * 0.44);
        canvas.drawLine(p1, p2, stroke);
      }
    } else {
      final outer = Path()
        ..addOval(Rect.fromCircle(center: c, radius: s * 0.36));
      final cutout = Path()
        ..addOval(
          Rect.fromCircle(
            center: Offset(s * 0.64, s * 0.36),
            radius: s * 0.31,
          ),
        );
      final crescent = Path.combine(PathOperation.difference, outer, cutout);
      canvas.drawPath(crescent, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _SunMoonPainter old) =>
      old.showSun != showSun || old.color != color;
}
