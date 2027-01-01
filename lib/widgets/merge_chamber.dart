import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/addon_models.dart';

/// Multi-stage merge chamber matching `craftforge_try.html`
/// (outer dashed ring, converging left/right tiles + `+`, shockwave, 6 sparks, checkmark & progress bar).
class MergeChamberWidget extends StatefulWidget {
  final int packCount;
  final int totalBytes;
  final MinecraftEdition? edition;
  final bool isMerging;
  final bool isComplete;
  final CfPalette palette;

  const MergeChamberWidget({
    super.key,
    required this.packCount,
    this.totalBytes = 0,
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
  late final AnimationController _spinCtrl;
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final tileColor = widget.edition == MinecraftEdition.java
        ? const Color(0xFFD97706)
        : const Color(0xFF15803D);

    final statusTitle = widget.isMerging
        ? 'Menggabungkan ${widget.packCount} fail...'
        : widget.isComplete
            ? 'Gabungan Berjaya!'
            : widget.packCount < 2
                ? 'Pilih minimum 2 fail'
                : 'Sedia untuk digabung';

    final statusSub = widget.isMerging
        ? 'Menyusun manifest & menyemak pertindihan fail'
        : widget.isComplete
            ? 'Fail sedia dibuka atau dikongsi'
            : '${widget.packCount} ${widget.edition?.shortName ?? "fail"} dipilih${widget.totalBytes > 0 ? " • ${formatBytes(widget.totalBytes)}" : ""}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 15),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.line),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 124,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: Listenable.merge([_spinCtrl, _pulseCtrl]),
              builder: (context, _) {
                final t = _spinCtrl.value;
                final pulse = _pulseCtrl.value;
                final shift = widget.isMerging
                    ? 24.0 * (1 - math.sin(pulse * math.pi))
                    : 34.0;

                return Stack(
                  alignment: Alignment.center,
                  children: [
                    // Outer dashed guide ring + spinning arc + shockwave + 6 sparks
                    CustomPaint(
                      size: const Size(140, 124),
                      painter: _ChamberRingPainter(
                        spin: t,
                        pulse: pulse,
                        isMerging: widget.isMerging,
                        accent: p.accent,
                        lineColor: p.lineStrong,
                      ),
                    ),
                    // Left & right pack tiles converging during merge
                    if (!widget.isComplete) ...[
                      Transform.translate(
                        offset: Offset(-shift, 0),
                        child: _TileBox(
                          color: tileColor,
                          icon: Icons.layers_rounded,
                        ),
                      ),
                      Opacity(
                        opacity: widget.isMerging ? 0.25 : 1.0,
                        child: Text(
                          '+',
                          style: TextStyle(
                            color: p.fg3,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Transform.translate(
                        offset: Offset(shift, 0),
                        child: _TileBox(
                          color: widget.edition == MinecraftEdition.java
                              ? const Color(0xFFB45309)
                              : const Color(0xFF0369A1),
                          icon: Icons.auto_awesome_rounded,
                        ),
                      ),
                    ] else
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.6, end: 1.0),
                        duration: const Duration(milliseconds: 380),
                        curve: CfCurves.springOut,
                        builder: (_, scale, child) =>
                            Transform.scale(scale: scale, child: child),
                        child: Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: p.accent,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: p.accent.withValues(alpha: 0.28),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.check_rounded,
                            color: p.onAccent,
                            size: 30,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Text(
            statusTitle,
            style: TextStyle(
              color: p.fg,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            statusSub,
            style: TextStyle(
              color: p.fg3,
              fontSize: 11.8,
            ),
          ),
          const SizedBox(height: 11),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: widget.isMerging
                  ? null
                  : (widget.isComplete ? 1.0 : 0.0),
              minHeight: 5,
              backgroundColor: p.card2,
              valueColor: AlwaysStoppedAnimation<Color>(p.accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _TileBox extends StatelessWidget {
  final Color color;
  final IconData icon;

  const _TileBox({required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: Colors.white, size: 22),
    );
  }
}

class _ChamberRingPainter extends CustomPainter {
  final double spin;
  final double pulse;
  final bool isMerging;
  final Color accent;
  final Color lineColor;

  const _ChamberRingPainter({
    required this.spin,
    required this.pulse,
    required this.isMerging,
    required this.accent,
    required this.lineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);

    // Dashed outer ring
    final dashPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    const dashes = 20;
    const rOuter = 54.0;
    for (var i = 0; i < dashes; i++) {
      final start = (i / dashes) * math.pi * 2 + spin * 0.4;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: rOuter),
        start,
        0.16,
        false,
        dashPaint,
      );
    }

    if (isMerging) {
      // Spinning accent arc
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: 44),
        spin * math.pi * 2,
        math.pi * 0.65,
        false,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round,
      );
      // Expanding shockwave ring
      canvas.drawCircle(
        c,
        24 + pulse * 38,
        Paint()
          ..color = accent.withValues(alpha: (1 - pulse) * 0.48)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      // 6 radiating sparks
      for (var i = 0; i < 6; i++) {
        final a = (i / 6) * math.pi * 2 + spin * math.pi * 2;
        final pt = c + Offset(math.cos(a), math.sin(a)) * (26 + pulse * 30);
        canvas.drawCircle(
          pt,
          2.2 * (1 - pulse * 0.4),
          Paint()..color = accent.withValues(alpha: (1 - pulse) * 0.85),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ChamberRingPainter old) =>
      old.spin != spin || old.pulse != pulse || old.isMerging != isMerging;
}
