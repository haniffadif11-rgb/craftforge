import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/addon_models.dart';

class EditionBadge extends StatelessWidget {
  final MinecraftEdition edition;
  final CfPalette palette;
  final bool compact;

  const EditionBadge({
    super.key,
    required this.edition,
    required this.palette,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isBedrock = edition == MinecraftEdition.bedrock;
    final bg = isBedrock ? palette.bedrockBg : palette.javaBg;
    final fg = isBedrock ? palette.bedrockFg : palette.javaFg;
    final border = isBedrock ? palette.bedrockBorder : palette.javaBorder;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3.5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border, width: 0.9),
      ),
      child: Text(
        edition.label,
        style: TextStyle(
          color: fg,
          fontSize: compact ? 9.5 : 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.55,
          height: 1.0,
        ),
      ),
    );
  }
}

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
        color: const Color(0xB8000000),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x2EFFFFFF), width: 0.8),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFFF5F5F7),
          fontSize: 10,
          fontWeight: FontWeight.w700,
          height: 1.0,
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
    this.size = 18,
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
      ..strokeWidth = s * 0.095
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (showSun) {
      canvas.drawCircle(c, s * 0.21, stroke);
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
