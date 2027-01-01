import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/constants.dart';
import 'providers/app_state.dart';
import 'screens/boot_splash_screen.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'screens/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase init notice: $e');
  }

  final appState = AppState();
  await appState.initialize();

  runApp(CraftForgeApp(state: appState));
}

class CraftForgeApp extends StatefulWidget {
  final AppState state;

  const CraftForgeApp({super.key, required this.state});

  @override
  State<CraftForgeApp> createState() => _CraftForgeAppState();
}

class _CraftForgeAppState extends State<CraftForgeApp> {
  bool _bootSplashDone = false;

  /// Normalizes portrait phones whose Android "Smallest width" DPI is set high
  /// (e.g. 500dp) back to a comfortable 390dp logical width so text, icons,
  /// cards, and the Liquid Glass dock stay normal-sized.
  Widget _normalizeHighDpiPhone(BuildContext context, Widget? child) {
    if (child == null) return const SizedBox.shrink();
    final mq = MediaQuery.of(context);
    final realW = mq.size.width;
    final realH = mq.size.height;
    final isHighDpiPortraitPhone =
        realH > 0 && realW > 420 && (realW / realH) < 0.72;
    if (!isHighDpiPortraitPhone) return child;

    const targetWidth = 390.0;
    final factor = (realW / targetWidth).clamp(1.0, 1.4);
    final scaledMq = mq.copyWith(
      size: Size(realW / factor, realH / factor),
      padding: mq.padding / factor,
      viewPadding: mq.viewPadding / factor,
      viewInsets: mq.viewInsets / factor,
      devicePixelRatio: mq.devicePixelRatio * factor,
    );

    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox(
        width: scaledMq.size.width,
        height: scaledMq.size.height,
        child: MediaQuery(
          data: scaledMq,
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final palette = state.palette;

        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness:
                palette.isLight ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: palette.bg,
            systemNavigationBarIconBrightness:
                palette.isLight ? Brightness.dark : Brightness.light,
          ),
        );

        final showSplash =
            !_bootSplashDone || state.phase == AppRoutePhase.booting;

        return MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: palette.toThemeData(),
          builder: _normalizeHighDpiPhone,
          home: AnimatedSwitcher(
            duration: const Duration(milliseconds: 420),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.97, end: 1.0).animate(anim),
                child: child,
              ),
            ),
            child: showSplash
                ? BootSplashScreen(
                    key: const ValueKey('boot_splash'),
                    palette: palette,
                    onComplete: () {
                      if (mounted) {
                        setState(() => _bootSplashDone = true);
                      }
                    },
                  )
                : switch (state.phase) {
                    AppRoutePhase.booting => BootSplashScreen(
                        key: const ValueKey('boot'),
                        palette: palette,
                        onComplete: () {},
                      ),
                    AppRoutePhase.login => LoginScreen(
                        key: const ValueKey('login'),
                        state: state,
                      ),
                    AppRoutePhase.welcome => WelcomeScreen(
                        key: const ValueKey('welcome'),
                        state: state,
                      ),
                    AppRoutePhase.home => HomeShell(
                        key: const ValueKey('home'),
                        state: state,
                      ),
                  },
          ),
        );
      },
    );
  }
}
