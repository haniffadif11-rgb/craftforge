import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/constants.dart';
import '../models/addon_models.dart';
import '../models/app_models.dart';
import '../providers/app_state.dart';
import '../widgets/edition_badge.dart';
import '../widgets/ios_settings_widgets.dart';
import 'about_screen.dart';
import 'bug_report_screen.dart';

class SettingsScreen extends StatelessWidget {
  final AppState state;

  const SettingsScreen({super.key, required this.state});

  void _confirmClearStorage(BuildContext context) {
    final p = state.palette;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: p.lineStrong),
        ),
        title: Text(
          'Kosongkan Storan Tempatan?',
          style: TextStyle(color: p.fg, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Semua fail addon/mod yang dimuat turun dan hasil gabungan (${formatBytes(state.storageBytes)}) akan dipadam daripada peranti ini.',
          style: TextStyle(color: p.fg2, fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Batal', style: TextStyle(color: p.fg2)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await state.clearAllLocalFiles();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Storan tempatan telah dikosongkan.'),
                  ),
                );
              }
            },
            child: Text(
              'Padam Semua',
              style: TextStyle(color: p.danger, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmSignOut(BuildContext context) {
    final p = state.palette;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: p.lineStrong),
        ),
        title: Text(
          'Log Keluar Akaun?',
          style: TextStyle(color: p.fg, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Anda perlu log masuk semula untuk mengakses katalog dan penyegerakan akaun.',
          style: TextStyle(color: p.fg2, fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Batal', style: TextStyle(color: p.fg2)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await state.signOut();
            },
            child: Text(
              'Log Keluar',
              style: TextStyle(color: p.danger, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = state.palette;
    final user = state.user;
    final bottomPad = MediaQuery.of(context).padding.bottom + 108;

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.only(bottom: bottomPad),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Text(
              'Tetapan',
              style: TextStyle(
                color: p.fg,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.9,
              ),
            ),
          ),
          // STATIC, NON-CLICKABLE User Profile Card (per explicit user request: NO tap action, NO chevron!)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.line, width: 0.8),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: p.card2,
                    shape: BoxShape.circle,
                    border: Border.all(color: p.lineStrong),
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.center,
                  child: (user?.photoUrl != null && user!.photoUrl!.isNotEmpty)
                      ? CachedNetworkImage(
                          imageUrl: user.photoUrl!,
                          fit: BoxFit.cover,
                          width: 52,
                          height: 52,
                        )
                      : Text(
                          user?.initial ?? 'U',
                          style: TextStyle(
                            color: p.fg,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.displayName ?? 'Pengguna',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.fg,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.email.isNotEmpty == true
                            ? user!.email
                            : (user?.provider.label ?? ''),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.fg3,
                          fontSize: 12.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // PAPARAN section
          IosSectionHeader(title: 'Paparan', palette: p),
          IosInsetGroup(
            palette: p,
            children: [
              IosSettingRow(
                palette: p,
                leading: IosRowIcon(
                  bgColor: p.isLight
                      ? const Color(0xFFFF9500)
                      : const Color(0xFF3A3A3C),
                  child: SunMoonIcon(
                    showSun: p.isLight,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
                title: 'Mod Cerah',
                subtitle: p.isLight ? 'Cerahan bersih' : 'Hitam OLED',
                trailing: IosPillSwitch(
                  value: state.displayMode == AppDisplayMode.light,
                  palette: p,
                  onChanged: (val) => state.setDisplayMode(
                    val ? AppDisplayMode.light : AppDisplayMode.oled,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 11, 15, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IosRowIcon(
                          bgColor: p.isEmerald
                              ? const Color(0xFF16A34A)
                              : const Color(0xFF27272A),
                          child: const Icon(
                            Icons.palette_outlined,
                            color: Colors.white,
                            size: 17,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Text(
                          'Warna Tema',
                          style: TextStyle(
                            color: p.fg,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 11),
                    Row(
                      children: [
                        _AccentChoice(
                          label: 'Monokrom',
                          dotColor: p.isLight
                              ? const Color(0xFF111113)
                              : const Color(0xFFFFFFFF),
                          active: state.accentStyle == AppAccentStyle.mono,
                          palette: p,
                          onTap: () => state.setAccentStyle(AppAccentStyle.mono),
                        ),
                        const SizedBox(width: 10),
                        _AccentChoice(
                          label: 'Emerald Solid',
                          dotColor: const Color(0xFF16A34A),
                          active: state.accentStyle == AppAccentStyle.emerald,
                          palette: p,
                          onTap: () =>
                              state.setAccentStyle(AppAccentStyle.emerald),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          // APLIKASI section
          IosSectionHeader(title: 'Aplikasi', palette: p),
          IosInsetGroup(
            palette: p,
            children: [
              IosSettingRow(
                palette: p,
                leading: const IosRowIcon(
                  bgColor: Color(0xFFFF3B30),
                  child: Icon(
                    Icons.bug_report_outlined,
                    color: Colors.white,
                    size: 17,
                  ),
                ),
                title: 'Lapor Bug',
                subtitle: 'Hantar gambar/video masalah ke admin',
                showChevron: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BugReportScreen(state: state),
                  ),
                ),
              ),
              IosSettingRow(
                palette: p,
                leading: const IosRowIcon(
                  bgColor: Color(0xFF5E5CE6),
                  child: Icon(
                    Icons.storage_rounded,
                    color: Colors.white,
                    size: 17,
                  ),
                ),
                title: 'Storan Tempatan',
                subtitle: formatBytes(state.storageBytes),
                showChevron: true,
                onTap: () => _confirmClearStorage(context),
              ),
              IosSettingRow(
                palette: p,
                leading: const IosRowIcon(
                  bgColor: Color(0xFF0A84FF),
                  child: Icon(
                    Icons.info_outline_rounded,
                    color: Colors.white,
                    size: 17,
                  ),
                ),
                title: 'Info Aplikasi',
                subtitle: 'v${AppConstants.appVersion}  •  ${AppConstants.developerName}',
                showChevron: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AboutScreen(state: state),
                  ),
                ),
              ),
            ],
          ),

          // AKAUN section
          IosSectionHeader(title: 'Akaun', palette: p),
          IosInsetGroup(
            palette: p,
            children: [
              InkWell(
                onTap: () => _confirmSignOut(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Center(
                    child: Text(
                      'Log Keluar',
                      style: TextStyle(
                        color: p.danger,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccentChoice extends StatelessWidget {
  final String label;
  final Color dotColor;
  final bool active;
  final CfPalette palette;
  final VoidCallback onTap;

  const _AccentChoice({
    required this.label,
    required this.dotColor,
    required this.active,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          decoration: BoxDecoration(
            color: active ? palette.card2 : palette.bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? palette.accent : palette.line,
              width: active ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.lineStrong, width: 0.8),
                ),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.fg,
                    fontSize: 12.6,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
