import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/addon_models.dart';

/// Multi-stage animated merge chamber (orbit -> shockwave/sparks -> done burst).
class MergeChamberWidget extends StatefulWidget {
  final int packCount;
  final MinecraftEdition? edition;
  final bool isMerging;
  final bool isComplete;
  final CfPalette palette;

  const MergeChamberWidget({
    super.key,
    required this.packCount,
    required this.edition,
    required this.isMerging,
    required this.isComplete,
    required this.palette,
  });

  @override
  State<MergeChamberWidget> createState() => _MergeChamberWidgetState();
}

class _MergeChamberWidgetState extends State<MergeChamberWidget>
    with TickerProviderStateMixin {
  late final AnimationController _orbitCtrl;
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant MergeChamberWidget old) {
    super.didUpdateWidget(old);
    if (widget.isMerging && !old.isMerging) {
      _orbitCtrl.duration = const Duration(milliseconds: 1400);
      _orbitCtrl.repeat();
    } else if (!widget.isMerging && old.isMerging) {
      _orbitCtrl.duration = const Duration(seconds: 6);
      _orbitCtrl.repeat();
    }
  }

  @override
  void dispose() {
    _orbitCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final coreColor = widget.edition == MinecraftEdition.bedrock
        ? p.bedrockFg
        : widget.edition == MinecraftEdition.java
            ? p.javaFg
            : p.accent;

    return Container(
      height: 192,
      width: double.infinity,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.line),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Shockwave rings during merge or idle subtle rings
          AnimatedBuilder(
            animation: Listenable.merge([_orbitCtrl, _pulseCtrl]),
            builder: (context, _) {
              return CustomPaint(
                size: const Size(240, 180),
                painter: _ChamberPainter(
                  orbitProgress: _orbitCtrl.value,
                  pulseProgress: _pulseCtrl.value,
                  packCount: widget.packCount.clamp(0, 6),
                  isMerging: widget.isMerging,
                  isComplete: widget.isComplete,
                  accent: coreColor,
                  lineColor: p.lineStrong,
                  card2: p.card2,
                ),
              );
            },
          ),
          // Core cube / check emblem
          AnimatedContainer(
            duration: const Duration(milliseconds: 360),
            curve: CfCurves.springOut,
            width: widget.isMerging ? 68 : 60,
            height: widget.isMerging ? 68 : 60,
            decoration: BoxDecoration(
              color: widget.isComplete ? coreColor : p.bg,
              shape: BoxShape.circle,
              border: Border.all(
                color: widget.isMerging || widget.isComplete
                    ? coreColor
                    : p.lineStrong,
                width: 1.6,
              ),
              boxShadow: (widget.isMerging || widget.isComplete)
                  ? [
                      BoxShadow(
                        color: coreColor.withValues(alpha: 0.28),
                        blurRadius: 24,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              widget.isComplete
                  ? Icons.check_rounded
                  : (widget.isMerging
                      ? Icons.layers_rounded
                      : Icons.inventory_2_outlined),
              size: 28,
              color: widget.isComplete ? p.onAccent : coreColor,
            ),
          ),
          // Status caption at bottom of chamber
          Positioned(
            bottom: 12,
            left: 16,
            right: 16,
            child: Text(
              widget.isMerging
                  ? 'Menggabungkan ${widget.packCount} pek...'
                  : widget.isComplete
                      ? 'Gabungan selesai & sedia dikongsi'
                      : widget.packCount < 2
                          ? 'Pilih sekurang-kurangnya 2 fail untuk bermula'
                          : '${widget.packCount} fail dipilih (${widget.edition?.shortName ?? "Edisi bercampur"})',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: widget.isComplete ? coreColor : p.fg2,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChamberPainter extends CustomPainter {
  final double orbitProgress;
  final double pulseProgress;
  final int packCount;
  final bool isMerging;
  final bool isComplete;
  final Color accent;
  final Color lineColor;
  final Color card2;

  const _ChamberPainter({
    required this.orbitProgress,
    required this.pulseProgress,
    required this.packCount,
    required this.isMerging,
    required this.isComplete,
    required this.accent,
    required this.lineColor,
    required this.card2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2 - 8);

    // Guide ring
    canvas.drawCircle(
      c,
      62,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Shockwave ring when merging
    if (isMerging) {
      final r = 34 + pulseProgress * 56;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = accent.withValues(alpha: (1 - pulseProgress) * 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );

      // Subtle sparks radiating outwards
      for (var i = 0; i < 8; i++) {
        final a = (i / 8) * math.pi * 2 + orbitProgress * math.pi * 2;
        final sr = 38 + pulseProgress * 44;
        final sp = c + Offset(math.cos(a), math.sin(a)) * sr;
        canvas.drawCircle(
          sp,
          2.1 * (1 - pulseProgress * 0.5),
          Paint()..color = accent.withValues(alpha: (1 - pulseProgress) * 0.8),
        );
      }
    }

    // Orbiting pack nodes
    final nodeCount = packCount == 0 ? 2 : packCount;
    final orbitRadius = isMerging
        ? 62 - (math.sin(pulseProgress * math.pi) * 26)
        : (isComplete ? 70.0 : 62.0);
    for (var i = 0; i < nodeCount; i++) {
      final angle = (i / nodeCount) * math.pi * 2 + orbitProgress * math.pi * 2;
      final pt = c + Offset(math.cos(angle), math.sin(angle)) * orbitRadius;
      canvas.drawCircle(
        pt,
        isMerging ? 8 : 7,
        Paint()..color = i < packCount ? accent : card2,
      );
      canvas.drawCircle(
        pt,
        isMerging ? 8 : 7,
        Paint()
          ..color = i < packCount ? accent.withValues(alpha: 0.4) : lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ChamberPainter old) =>
      old.orbitProgress != orbitProgress ||
      old.pulseProgress != pulseProgress ||
      old.packCount != packCount ||
      old.isMerging != isMerging ||
      old.isComplete != isComplete ||
      old.accent != accent;
}
