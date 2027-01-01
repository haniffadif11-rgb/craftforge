import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/constants.dart';
import '../providers/app_state.dart';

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
      duration: const Duration(seconds: 4),
    )..repeat();
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..forward();
    _finishTimer = Timer(const Duration(milliseconds: 2550), () {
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
    final topLogos = widget.state.catalogItems
        .map((e) => e.logoUrl)
        .whereType<String>()
        .where((u) => u.isNotEmpty)
        .take(5)
        .toList();

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Subtle floating top addon/mod icons orbiting behind the welcome logo
            if (topLogos.isNotEmpty)
              AnimatedBuilder(
                animation: _floatCtrl,
                builder: (context, _) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      for (var i = 0; i < topLogos.length; i++)
                        _buildFloatingTile(
                          index: i,
                          total: topLogos.length,
                          url: topLogos[i],
                          t: _floatCtrl.value,
                          palette: p,
                        ),
                    ],
                  );
                },
              ),
            // Main welcome center card
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.72, end: 1.0),
                  duration: const Duration(milliseconds: 700),
                  curve: CfCurves.springOut,
                  builder: (_, scale, child) =>
                      Transform.scale(scale: scale, child: child),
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
                          blurRadius: 28,
                          offset: const Offset(0, 12),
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
                const SizedBox(height: 24),
                Text(
                  'Selamat datang,',
                  style: TextStyle(
                    color: p.fg2,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  userName,
                  style: TextStyle(
                    color: p.fg,
                    fontSize: 31,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.9,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Menyediakan katalog Bedrock & Java untuk anda...',
                  style: TextStyle(
                    color: p.fg3,
                    fontSize: 12.8,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 26),
                SizedBox(
                  width: 164,
                  height: 4,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: AnimatedBuilder(
                      animation: _progressCtrl,
                      builder: (_, __) => LinearProgressIndicator(
                        value: _progressCtrl.value,
                        backgroundColor: p.card2,
                        valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingTile({
    required int index,
    required int total,
    required String url,
    required double t,
    required CfPalette palette,
  }) {
    final angle = (index / total) * math.pi * 2 + t * math.pi * 0.4;
    final radiusX = 128.0 + (index.isEven ? 8 : -8);
    final radiusY = 172.0;
    final dx = math.cos(angle) * radiusX;
    final dy = math.sin(angle) * radiusY + math.sin(t * math.pi * 2 + index) * 8;

    return Transform.translate(
      offset: Offset(dx, dy),
      child: Opacity(
        opacity: 0.72,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: palette.lineStrong),
          ),
          clipBehavior: Clip.antiAlias,
          child: CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            placeholder: (_, __) => const SizedBox.shrink(),
            errorWidget: (_, __, ___) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
