import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class LiquidGlassNav extends StatefulWidget {
  final int activeIndex;
  final ValueChanged<int> onTap;
  final CfPalette palette;
  final int activeDownloads;

  const LiquidGlassNav({
    super.key,
    required this.activeIndex,
    required this.onTap,
    required this.palette,
    this.activeDownloads = 0,
  });

  @override
  State<LiquidGlassNav> createState() => _LiquidGlassNavState();
}

class _LiquidGlassNavState extends State<LiquidGlassNav>
    with SingleTickerProviderStateMixin {
  late final AnimationController _emergeCtrl;
  late final Animation<double> _emergeCurve;

  @override
  void initState() {
    super.initState();
    _emergeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    _emergeCurve = CurvedAnimation(
      parent: _emergeCtrl,
      curve: CfCurves.springOut,
    );
    _emergeCtrl.forward();
  }

  @override
  void dispose() {
    _emergeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Stack(
      children: [
        // Readability scrim beneath floating glass dock
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 112 + bottomPad,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    p.bg.withValues(alpha: 0.0),
                    p.bg.withValues(alpha: 0.80),
                    p.bg,
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 12 + bottomPad,
          child: AnimatedBuilder(
            animation: _emergeCurve,
            builder: (context, child) {
              final t = _emergeCurve.value;
              final dy = (1.0 - t) * 44.0;
              final scale = 0.90 + 0.10 * t;
              return Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, dy),
                  child: Transform.scale(scale: scale, child: child),
                ),
              );
            },
            child: RepaintBoundary(
              child: Container(
                height: 66,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(34),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: p.isLight ? 0.14 : 0.65),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(34),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: p.dockTint,
                        borderRadius: BorderRadius.circular(34),
                        border: Border.all(
                          color: p.dockBorder,
                          width: 1.0,
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: p.isLight ? 0.35 : 0.12),
                            Colors.white.withValues(alpha: p.isLight ? 0.05 : 0.02),
                          ],
                        ),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final itemWidth = constraints.maxWidth / 4;
                          return Stack(
                            children: [
                              // Elastic gliding liquid pill
                              AnimatedPositioned(
                                duration: const Duration(milliseconds: 420),
                                curve: CfCurves.springOut,
                                left: widget.activeIndex * itemWidth,
                                top: 0,
                                bottom: 0,
                                width: itemWidth,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: p.dockPill,
                                    borderRadius: BorderRadius.circular(28),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: p.isLight ? 0.72 : 0.20,
                                      ),
                                      width: 0.9,
                                    ),
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  _NavTabItem(
                                    index: 0,
                                    label: 'Jelajah',
                                    active: widget.activeIndex == 0,
                                    palette: p,
                                    onTap: () => widget.onTap(0),
                                    kind: _NavIconKind.explore,
                                  ),
                                  _NavTabItem(
                                    index: 1,
                                    label: 'Muat Turun',
                                    active: widget.activeIndex == 1,
                                    palette: p,
                                    onTap: () => widget.onTap(1),
                                    kind: _NavIconKind.downloads,
                                    badgeCount: widget.activeDownloads,
                                  ),
                                  _NavTabItem(
                                    index: 2,
                                    label: 'Gabung',
                                    active: widget.activeIndex == 2,
                                    palette: p,
                                    onTap: () => widget.onTap(2),
                                    kind: _NavIconKind.merge,
                                  ),
                                  _NavTabItem(
                                    index: 3,
                                    label: 'Tetapan',
                                    active: widget.activeIndex == 3,
                                    palette: p,
                                    onTap: () => widget.onTap(3),
                                    kind: _NavIconKind.settings,
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

enum _NavIconKind { explore, downloads, merge, settings }

class _NavTabItem extends StatelessWidget {
  final int index;
  final String label;
  final bool active;
  final CfPalette palette;
  final VoidCallback onTap;
  final _NavIconKind kind;
  final int badgeCount;

  const _NavTabItem({
    required this.index,
    required this.label,
    required this.active,
    required this.palette,
    required this.onTap,
    required this.kind,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final fg = active
        ? (palette.isEmerald && !palette.isLight
            ? const Color(0xFF4ADE80)
            : palette.accent)
        : palette.fg2;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedScale(
                  scale: active ? 1.08 : 1.0,
                  duration: const Duration(milliseconds: 260),
                  curve: CfCurves.springOut,
                  child: CustomPaint(
                    size: const Size.square(22),
                    painter: _NavIconPainter(kind: kind, color: fg, active: active),
                  ),
                ),
                if (badgeCount > 0)
                  Positioned(
                    right: -7,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1),
                      decoration: BoxDecoration(
                        color: palette.accent,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '$badgeCount',
                        style: TextStyle(
                          color: palette.onAccent,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3.5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 9.8,
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                letterSpacing: -0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavIconPainter extends CustomPainter {
  final _NavIconKind kind;
  final Color color;
  final bool active;

  const _NavIconPainter({
    required this.kind,
    required this.color,
    required this.active,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = active ? 2.05 : 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (kind) {
      case _NavIconKind.explore:
        canvas.drawCircle(Offset(s / 2, s / 2), s * 0.40, p);
        final diamond = Path()
          ..moveTo(s * 0.67, s * 0.33)
          ..lineTo(s * 0.56, s * 0.56)
          ..lineTo(s * 0.33, s * 0.67)
          ..lineTo(s * 0.44, s * 0.44)
          ..close();
        if (active) {
          canvas.drawPath(
            diamond,
            Paint()
              ..color = color.withValues(alpha: 0.25)
              ..style = PaintingStyle.fill,
          );
        }
        canvas.drawPath(diamond, p);
      case _NavIconKind.downloads:
        canvas.drawLine(Offset(s * 0.5, s * 0.16), Offset(s * 0.5, s * 0.62), p);
        final arrow = Path()
          ..moveTo(s * 0.30, s * 0.44)
          ..lineTo(s * 0.5, s * 0.63)
          ..lineTo(s * 0.70, s * 0.44);
        canvas.drawPath(arrow, p);
        final tray = Path()
          ..moveTo(s * 0.16, s * 0.66)
          ..lineTo(s * 0.16, s * 0.78)
          ..quadraticBezierTo(s * 0.16, s * 0.85, s * 0.24, s * 0.85)
          ..lineTo(s * 0.76, s * 0.85)
          ..quadraticBezierTo(s * 0.84, s * 0.85, s * 0.84, s * 0.78)
          ..lineTo(s * 0.84, s * 0.66);
        canvas.drawPath(tray, p);
      case _NavIconKind.merge:
        final top = Path()
          ..moveTo(s * 0.5, s * 0.14)
          ..lineTo(s * 0.86, s * 0.33)
          ..lineTo(s * 0.5, s * 0.52)
          ..lineTo(s * 0.14, s * 0.33)
          ..close();
        if (active) {
          canvas.drawPath(
            top,
            Paint()
              ..color = color.withValues(alpha: 0.22)
              ..style = PaintingStyle.fill,
          );
        }
        canvas.drawPath(top, p);
        final mid = Path()
          ..moveTo(s * 0.14, s * 0.54)
          ..lineTo(s * 0.5, s * 0.72)
          ..lineTo(s * 0.86, s * 0.54);
        canvas.drawPath(mid, p);
        final bot = Path()
          ..moveTo(s * 0.14, s * 0.71)
          ..lineTo(s * 0.5, s * 0.88)
          ..lineTo(s * 0.86, s * 0.71);
        canvas.drawPath(bot, p);
      case _NavIconKind.settings:
        canvas.drawLine(Offset(s * 0.14, s * 0.30), Offset(s * 0.86, s * 0.30), p);
        canvas.drawLine(Offset(s * 0.14, s * 0.70), Offset(s * 0.86, s * 0.70), p);
        final fill = Paint()
          ..color = active ? color : color.withValues(alpha: 0.0)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(Offset(s * 0.34, s * 0.30), s * 0.11, fill);
        canvas.drawCircle(Offset(s * 0.34, s * 0.30), s * 0.11, p);
        canvas.drawCircle(Offset(s * 0.66, s * 0.70), s * 0.11, fill);
        canvas.drawCircle(Offset(s * 0.66, s * 0.70), s * 0.11, p);
    }
  }

  @override
  bool shouldRepaint(covariant _NavIconPainter old) =>
      old.kind != kind || old.color != color || old.active != active;
}
