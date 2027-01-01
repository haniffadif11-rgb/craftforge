import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Authentic Liquid Glass bottom navigation capsule matching `craftforge_try.html` verbatim.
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
      duration: const Duration(milliseconds: 560),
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
        // Exact readability scrim: 0% -> 84% -> 98%
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 98 + bottomPad,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.56, 1.0],
                  colors: [
                    p.bg.withValues(alpha: 0.0),
                    p.bg.withValues(alpha: 0.84),
                    p.bg.withValues(alpha: 0.98),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 14,
          right: 14,
          bottom: 12 + bottomPad,
          child: AnimatedBuilder(
            animation: _emergeCurve,
            builder: (context, child) {
              final t = _emergeCurve.value;
              final dy = (1.0 - t) * 26.0;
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
                height: 62,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: Color(p.isLight ? 0x26000000 : 0x66000000),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                    if (p.isLight)
                      const BoxShadow(
                        color: Color(0x80FFFFFF),
                        blurRadius: 0,
                        spreadRadius: 1,
                        offset: Offset(0, -1),
                      ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 32, sigmaY: 32),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        gradient: p.dockGradient,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: p.dockBorder, width: 1.0),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final itemWidth = constraints.maxWidth / 4;
                          return Stack(
                            children: [
                              // Elastic gliding liquid glass pill
                              AnimatedPositioned(
                                duration: const Duration(milliseconds: 420),
                                curve: CfCurves.springOut,
                                left: widget.activeIndex * itemWidth,
                                top: 0,
                                bottom: 0,
                                width: itemWidth,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: p.dockPillGradient,
                                    borderRadius: BorderRadius.circular(25),
                                    border: Border.all(
                                      color: p.isEmerald
                                          ? const Color(0x6616A34A)
                                          : (p.isLight
                                              ? const Color(0x22111113)
                                              : const Color(0x47FFFFFF)),
                                      width: 1.0,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Color(
                                          p.isLight ? 0x21000000 : 0x29000000,
                                        ),
                                        blurRadius: 10,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  _NavTabItem(
                                    label: 'Teroka',
                                    active: widget.activeIndex == 0,
                                    palette: p,
                                    onTap: () => widget.onTap(0),
                                    kind: _NavIconKind.explore,
                                  ),
                                  _NavTabItem(
                                    label: 'Muat Turun',
                                    active: widget.activeIndex == 1,
                                    palette: p,
                                    onTap: () => widget.onTap(1),
                                    kind: _NavIconKind.downloads,
                                    badgeCount: widget.activeDownloads,
                                  ),
                                  _NavTabItem(
                                    label: 'Gabung',
                                    active: widget.activeIndex == 2,
                                    palette: p,
                                    onTap: () => widget.onTap(2),
                                    kind: _NavIconKind.merge,
                                  ),
                                  _NavTabItem(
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
  final String label;
  final bool active;
  final CfPalette palette;
  final VoidCallback onTap;
  final _NavIconKind kind;
  final int badgeCount;

  const _NavTabItem({
    required this.label,
    required this.active,
    required this.palette,
    required this.onTap,
    required this.kind,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final fg = active ? palette.dockActive : palette.dockInactive;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedSlide(
          offset: Offset(0, active ? -0.04 : 0),
          duration: const Duration(milliseconds: 220),
          curve: CfCurves.smoothOut,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  CustomPaint(
                    size: const Size.square(20),
                    painter: _NavIconPainter(
                      kind: kind,
                      color: fg,
                      active: active,
                    ),
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      right: -7,
                      top: -4,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 15),
                        height: 15,
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: palette.accent,
                          borderRadius: BorderRadius.circular(999),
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
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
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
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (kind) {
      case _NavIconKind.explore:
        canvas.drawCircle(Offset(s / 2, s / 2), s * 0.39, p);
        final diamond = Path()
          ..moveTo(s * 0.675, s * 0.325)
          ..lineTo(s * 0.587, s * 0.587)
          ..lineTo(s * 0.325, s * 0.675)
          ..lineTo(s * 0.412, s * 0.412)
          ..close();
        canvas.drawPath(
          diamond,
          Paint()
            ..color = color.withValues(alpha: 0.2)
            ..style = PaintingStyle.fill,
        );
        canvas.drawPath(diamond, p);
      case _NavIconKind.downloads:
        canvas.drawLine(Offset(s * 0.5, s * 0.14), Offset(s * 0.5, s * 0.62), p);
        final arrow = Path()
          ..moveTo(s * 0.29, s * 0.42)
          ..lineTo(s * 0.5, s * 0.63)
          ..lineTo(s * 0.71, s * 0.42);
        canvas.drawPath(arrow, p);
        final tray = Path()
          ..moveTo(s * 0.17, s * 0.71)
          ..lineTo(s * 0.17, s * 0.76)
          ..quadraticBezierTo(s * 0.17, s * 0.87, s * 0.29, s * 0.87)
          ..lineTo(s * 0.71, s * 0.87)
          ..quadraticBezierTo(s * 0.83, s * 0.87, s * 0.83, s * 0.76)
          ..lineTo(s * 0.83, s * 0.71);
        canvas.drawPath(tray, p);
      case _NavIconKind.merge:
        final top = Path()
          ..moveTo(s * 0.5, s * 0.13)
          ..lineTo(s * 0.85, s * 0.33)
          ..lineTo(s * 0.5, s * 0.53)
          ..lineTo(s * 0.15, s * 0.33)
          ..close();
        canvas.drawPath(
          top,
          Paint()
            ..color = color.withValues(alpha: 0.2)
            ..style = PaintingStyle.fill,
        );
        canvas.drawPath(top, p);
        final mid = Path()
          ..moveTo(s * 0.15, s * 0.51)
          ..lineTo(s * 0.5, s * 0.71)
          ..lineTo(s * 0.85, s * 0.51);
        canvas.drawPath(mid, p);
        final bot = Path()
          ..moveTo(s * 0.15, s * 0.69)
          ..lineTo(s * 0.5, s * 0.89)
          ..lineTo(s * 0.85, s * 0.69);
        canvas.drawPath(bot, p);
      case _NavIconKind.settings:
        canvas.drawLine(Offset(s * 0.17, s * 0.29), Offset(s * 0.83, s * 0.29), p);
        canvas.drawLine(Offset(s * 0.17, s * 0.71), Offset(s * 0.83, s * 0.71), p);
        final fill = Paint()
          ..color = color
          ..style = PaintingStyle.fill;
        canvas.drawCircle(Offset(s * 0.375, s * 0.29), s * 0.105, fill);
        canvas.drawCircle(Offset(s * 0.625, s * 0.71), s * 0.105, fill);
    }
  }

  @override
  bool shouldRepaint(covariant _NavIconPainter old) =>
      old.kind != kind || old.color != color || old.active != active;
}
