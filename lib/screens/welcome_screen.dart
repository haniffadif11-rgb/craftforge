import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/constants.dart';
import '../models/addon_models.dart';
import '../providers/app_state.dart';

/// Welcome splash matching `craftforge_try.html` (dashed orbit ring, floating pill cards, Mula Teroka CTA).
class WelcomeScreen extends StatefulWidget {
  final AppState state;

  const WelcomeScreen({super.key, required this.state});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _floatCtrl;
  late final AnimationController _progressCtrl;
  Timer? _finishTimer;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..forward();
    _finishTimer = Timer(const Duration(milliseconds: 3000), () {
      if (mounted) widget.state.finishWelcome();
    });
  }

  @override
  void dispose() {
    _finishTimer?.cancel();
    _floatCtrl.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.state.palette;
    final userName = widget.state.user?.displayName.split(' ').first ?? 'Pemain';
    final floatingItems = widget.state.catalogItems.take(4).toList();

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'CRAFTFORGE',
                style: TextStyle(
                  color: p.fg3,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.3,
                ),
              ),
              SizedBox(
                height: 290,
                width: double.infinity,
                child: AnimatedBuilder(
                  animation: _floatCtrl,
                  builder: (context, child) {
                    final t = _floatCtrl.value;
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: const Size(220, 220),
                          painter: _DashedRingPainter(
                            angle: t * math.pi * 2,
                            color: p.lineStrong,
                          ),
                        ),
                        // Floating real addon pill cards around the logo
                        for (var i = 0; i < floatingItems.length; i++)
                          _FloatingAddonPill(
                            item: floatingItems[i],
                            offset: _pillOffset(i, t),
                            palette: p,
                          ),
                        child!,
                      ],
                    );
                  },
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.72, end: 1.0),
                    duration: const Duration(milliseconds: 650),
                    curve: CfCurves.springOut,
                    builder: (_, scale, c) =>
                        Transform.scale(scale: scale, child: c),
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: p.lineStrong, width: 1.2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.35),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset(
                        AppConstants.appIconAsset,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),
              Column(
                children: [
                  Text(
                    'Selamat Datang!',
                    style: TextStyle(
                      color: p.fg,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    userName,
                    style: TextStyle(
                      color: p.accent,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Menyediakan addon Bedrock dan mod Java teratas untuk anda.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: p.fg2,
                      fontSize: 12.6,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: 142,
                    height: 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: AnimatedBuilder(
                        animation: _progressCtrl,
                        builder: (_, _) => LinearProgressIndicator(
                          value: _progressCtrl.value,
                          backgroundColor: p.card2,
                          valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: 248,
                    height: 46,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: p.onAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      onPressed: widget.state.finishWelcome,
                      child: const Text(
                        'Mula Teroka',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Offset _pillOffset(int index, double t) {
    final bob = math.sin(t * math.pi * 6 + index * 1.4) * 5;
    return switch (index) {
      0 => Offset(-82, -88 + bob),
      1 => Offset(84, -66 - bob),
      2 => Offset(-84, 78 - bob),
      _ => Offset(84, 88 + bob),
    };
  }
}

class _FloatingAddonPill extends StatelessWidget {
  final AddonItem item;
  final Offset offset;
  final CfPalette palette;

  const _FloatingAddonPill({
    required this.item,
    required this.offset,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: offset,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 142),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: palette.lineStrong),
          boxShadow: const [
            BoxShadow(
              color: Color(0x28000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: palette.card2,
                borderRadius: BorderRadius.circular(7),
              ),
              clipBehavior: Clip.antiAlias,
              child: (item.logoUrl != null && item.logoUrl!.isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: item.logoUrl!,
                      fit: BoxFit.cover,
                    )
                  : Icon(
                      Icons.extension_rounded,
                      size: 14,
                      color: palette.fg3,
                    ),
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.fg,
                      fontSize: 10.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    item.edition.label,
                    style: TextStyle(
                      color: palette.fg3,
                      fontSize: 8.6,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedRingPainter extends CustomPainter {
  final double angle;
  final Color color;

  const _DashedRingPainter({required this.angle, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const count = 28;
    for (var i = 0; i < count; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: size.width / 2),
        angle + (i / count) * math.pi * 2,
        0.11,
        false,
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRingPainter old) => old.angle != angle;
}
