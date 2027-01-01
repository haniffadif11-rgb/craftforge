import 'package:flutter/material.dart';

import '../providers/app_state.dart';
import '../widgets/liquid_glass_nav.dart';
import 'downloads_screen.dart';
import 'explore_screen.dart';
import 'merger_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatelessWidget {
  final AppState state;

  const HomeShell({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final p = state.palette;

    return Scaffold(
      backgroundColor: p.bg,
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(
            index: state.activeTab,
            children: [
              ExploreScreen(state: state),
              DownloadsScreen(state: state),
              MergerScreen(state: state),
              SettingsScreen(state: state),
            ],
          ),
          LiquidGlassNav(
            activeIndex: state.activeTab,
            onTap: state.setActiveTab,
            palette: p,
            activeDownloads: state.activeDownloadsCount,
          ),
        ],
      ),
    );
  }
}
