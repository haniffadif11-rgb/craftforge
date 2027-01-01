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

/// iPhone inset-grouped SettingsScreen matching `craftforge_try.html` exactly:
/// - Static NON-CLICKABLE profile card (no chevron, no tap handler)
/// - `PAPARAN`: Mod Cerah switch + Monokrom (Opsyen A) checkmark row + Emerald Solid (Opsyen B) checkmark row
/// - `APLIKASI`: Lapor Bug (`Admin ›`), Storan Tempatan, Info Aplikasi (`v1.0.0 ›`)
/// - `AKAUN`: centered red Log Keluar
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
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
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
          // STATIC, NON-CLICKABLE User Profile Card
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(16),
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
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.email.isNotEmpty == true
                            ? user!.email
                            : 'Akaun CraftForge • ${user?.provider.label ?? ""}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.fg3, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // PAPARAN — exact HTML checkmark rows!
          IosSectionHeader(title: 'Paparan', palette: p),
          IosInsetGroup(
            palette: p,
            children: [
              IosSettingRow(
                palette: p,
                leading: IosRowIcon(
                  bgColor: p.accent,
                  child: SunMoonIcon(
                    showSun: p.isLight,
                    color: p.onAccent,
                    size: 16,
                  ),
                ),
                title: 'Mod Cerah (Light)',
                trailing: IosPillSwitch(
                  value: state.displayMode == AppDisplayMode.light,
                  palette: p,
                  onChanged: (val) => state.setDisplayMode(
                    val ? AppDisplayMode.light : AppDisplayMode.oled,
                  ),
                ),
              ),
              IosSettingRow(
                palette: p,
                leading: const IosRowIcon(
                  bgColor: Color(0xFF27272A),
                  child: Icon(Icons.circle, color: Colors.white, size: 13),
                ),
                title: 'Monokrom (Opsyen A)',
                trailing: state.accentStyle == AppAccentStyle.mono
                    ? Text(
                        '✓',
                        style: TextStyle(
                          color: p.accent,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      )
                    : null,
                onTap: () => state.setAccentStyle(AppAccentStyle.mono),
              ),
              IosSettingRow(
                palette: p,
                leading: const IosRowIcon(
                  bgColor: Color(0xFF16A34A),
                  child: Icon(Icons.circle, color: Colors.white, size: 13),
                ),
                title: 'Emerald Solid (Opsyen B)',
                trailing: state.accentStyle == AppAccentStyle.emerald
                    ? Text(
                        '✓',
                        style: TextStyle(
                          color: p.accent,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      )
                    : null,
                onTap: () => state.setAccentStyle(AppAccentStyle.emerald),
              ),
            ],
          ),

          // APLIKASI
          IosSectionHeader(title: 'Aplikasi', palette: p),
          IosInsetGroup(
            palette: p,
            children: [
              IosSettingRow(
                palette: p,
                leading: const IosRowIcon(
                  bgColor: Color(0xFFDC2626),
                  child: Icon(
                    Icons.bug_report_outlined,
                    color: Colors.white,
                    size: 17,
                  ),
                ),
                title: 'Lapor Bug',
                trailing: Text(
                  state.submittedReports.isNotEmpty
                      ? '${state.submittedReports.length} laporan'
                      : 'Admin',
                  style: TextStyle(color: p.fg3, fontSize: 13),
                ),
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
                  bgColor: Color(0xFF3F3F46),
                  child: Icon(
                    Icons.storage_rounded,
                    color: Colors.white,
                    size: 17,
                  ),
                ),
                title: 'Storan Tempatan',
                trailing: Text(
                  formatBytes(state.storageBytes),
                  style: TextStyle(color: p.fg3, fontSize: 13),
                ),
                showChevron: true,
                onTap: () => _confirmClearStorage(context),
              ),
              IosSettingRow(
                palette: p,
                leading: IosRowIcon(
                  bgColor: p.accent,
                  child: Icon(
                    Icons.info_outline_rounded,
                    color: p.onAccent,
                    size: 17,
                  ),
                ),
                title: 'Info Aplikasi',
                trailing: Text(
                  'v${AppConstants.appVersion}',
                  style: TextStyle(color: p.fg3, fontSize: 13),
                ),
                showChevron: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AboutScreen(state: state),
                  ),
                ),
              ),
            ],
          ),

          // AKAUN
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
                        fontWeight: FontWeight.w600,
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
