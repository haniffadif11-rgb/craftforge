import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/constants.dart';
import 'providers/app_state.dart';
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

class CraftForgeApp extends StatelessWidget {
  final AppState state;

  const CraftForgeApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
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

        return MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: palette.toThemeData(),
          home: AnimatedSwitcher(
            duration: const Duration(milliseconds: 340),
            child: switch (state.phase) {
              AppRoutePhase.booting => Scaffold(
                  key: const ValueKey('boot'),
                  backgroundColor: palette.bg,
                  body: Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: palette.accent,
                    ),
                  ),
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
