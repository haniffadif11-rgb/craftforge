import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../core/app_theme.dart';
import '../core/constants.dart';
import '../providers/app_state.dart';
import '../services/app_updater_service.dart';
import '../widgets/ios_settings_widgets.dart';
import 'bug_report_screen.dart';

/// Flagship `Info CraftForge` screen modeled directly on the user's reference
/// screenshot (`Screenshot_20270101_180652.jpg`), preserving:
/// - Silent non-stop looping `assets/video/intro.mp4`
/// - Overlapping circular `dev_profile.jpg` avatar
/// - Real social buttons (NO Instagram; pure transparent TikTok glyph)
/// - Live GitHub Release update checker & Bug Report shortcut
class AboutScreen extends StatefulWidget {
  final AppState state;

  const AboutScreen({super.key, required this.state});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  VideoPlayerController? _videoCtrl;
  bool _videoReady = false;
  bool _checkingUpdate = false;

  @override
  void initState() {
    super.initState();
    _initLoopingSilentVideo();
  }

  Future<void> _initLoopingSilentVideo() async {
    try {
      final ctrl = VideoPlayerController.asset(AppConstants.introVideoAsset);
      _videoCtrl = ctrl;
      await ctrl.initialize();
      await ctrl.setVolume(0.0);
      await ctrl.setLooping(true);
      await ctrl.play();
      if (mounted) {
        setState(() => _videoReady = true);
      }
    } catch (_) {
      if (mounted) setState(() => _videoReady = false);
    }
  }

  @override
  void dispose() {
    _videoCtrl?.dispose();
    super.dispose();
  }

  Future<void> _openUrl(String url, {bool requireGithubHost = false}) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return;
    if (requireGithubHost &&
        uri.host != 'github.com' &&
        !uri.host.endsWith('.github.com')) {
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _checkForUpdates() async {
    if (_checkingUpdate) return;
    setState(() => _checkingUpdate = true);
    final p = widget.state.palette;

    try {
      final update = await AppUpdaterService.checkForUpdate();
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: p.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: p.lineStrong),
          ),
          title: Text(
            update != null ? 'Versi Baharu Tersedia!' : 'Sudah Terkini',
            style: TextStyle(color: p.fg, fontWeight: FontWeight.w800),
          ),
          content: Text(
            update != null
                ? 'Modra v${update.version} sedia dikemas kini terus di dalam aplikasi (versi anda: v${AppConstants.appVersion}).'
                : 'Anda sedang menggunakan versi terbaru (Modra v${AppConstants.appVersion}).',
            style: TextStyle(color: p.fg2, fontSize: 13.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Tutup', style: TextStyle(color: p.fg2)),
            ),
            if (update != null)
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: p.accent,
                  foregroundColor: p.onAccent,
                ),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _startInAppUpdate(update);
                },
                child: const Text('Kemas Kini'),
              ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is AppUpdateException
                ? e.message
                : 'Gagal menyemak kemas kini. Sila semak internet anda.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  Future<void> _startInAppUpdate(AppUpdateInfo info) async {
    final p = widget.state.palette;
    final cancelToken = CancelToken();
    var received = 0;
    var total = info.sizeBytes;
    var statusText = 'Memuat turun Modra v${info.version}...';
    var started = false;
    var finished = false;
    var failed = false;
    String? errorMsg;
    String? downloadedApkPath;

    if (!mounted) return;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dlgCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            if (!started) {
              started = true;
              Future.microtask(() async {
                try {
                  final apkPath = await AppUpdaterService.downloadAndVerifyApk(
                    info: info,
                    cancelToken: cancelToken,
                    onProgress: (r, t) {
                      if (!dlgCtx.mounted) return;
                      setModalState(() {
                        received = r;
                        total = t;
                        if (t > 0 && r >= t) {
                          statusText = 'Mengesahkan SHA-256...';
                        }
                      });
                    },
                  );
                  downloadedApkPath = apkPath;
                  finished = true;
                  if (!dlgCtx.mounted) return;
                  final allowed = await AppUpdaterService.canInstallPackages();
                  if (!allowed) {
                    setModalState(() {
                      statusText =
                          'APK disahkan! Benarkan Modra memasang kemas kini dalam Tetapan.';
                    });
                    return;
                  }
                  Navigator.of(dlgCtx).pop();
                  await AppUpdaterService.installApk(apkPath);
                } on DioException catch (e) {
                  if (CancelToken.isCancel(e)) {
                    if (dlgCtx.mounted) Navigator.of(dlgCtx).pop();
                    return;
                  }
                  failed = true;
                  errorMsg = 'Muat turun gagal. Sila cuba lagi.';
                  if (dlgCtx.mounted) setModalState(() {});
                } catch (e) {
                  failed = true;
                  errorMsg = e.toString();
                  if (dlgCtx.mounted) setModalState(() {});
                }
              });
            }

            final ratio = total > 0 ? (received / total).clamp(0.0, 1.0) : null;
            final pct = ratio != null ? '${(ratio * 100).round()}%' : '';
            final mbReceived = (received / (1024 * 1024)).toStringAsFixed(1);
            final mbTotal = total > 0
                ? ' / ${(total / (1024 * 1024)).toStringAsFixed(1)} MB'
                : ' MB';

            return AlertDialog(
              backgroundColor: p.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: p.lineStrong),
              ),
              title: Text(
                failed
                    ? 'Kemas Kini Gagal'
                    : (finished ? 'Sedia Dipasang' : 'Mengemas Kini Modra'),
                style: TextStyle(color: p.fg, fontWeight: FontWeight.w800),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    failed ? (errorMsg ?? 'Ralat tidak diketahui.') : statusText,
                    style: TextStyle(color: p.fg2, fontSize: 13.5),
                  ),
                  if (!failed && !finished) ...[
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 7,
                        backgroundColor: p.line,
                        color: p.accent,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$mbReceived$mbTotal',
                          style: TextStyle(color: p.fg3, fontSize: 12),
                        ),
                        Text(
                          pct,
                          style: TextStyle(
                            color: p.fg,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
              actions: [
                if (!finished || failed)
                  TextButton(
                    onPressed: () {
                      if (!finished && !failed && !cancelToken.isCancelled) {
                        cancelToken.cancel();
                      } else {
                        Navigator.of(dlgCtx).pop();
                      }
                    },
                    child: Text(
                      failed ? 'Tutup' : 'Batal',
                      style: TextStyle(color: p.fg2),
                    ),
                  ),
                if (finished && downloadedApkPath != null) ...[
                  TextButton(
                    onPressed: () => Navigator.of(dlgCtx).pop(),
                    child: Text('Nanti', style: TextStyle(color: p.fg2)),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: p.onAccent,
                    ),
                    onPressed: () async {
                      final allowed =
                          await AppUpdaterService.canInstallPackages();
                      if (!allowed) {
                        await AppUpdaterService.openInstallPermissionSettings();
                        return;
                      }
                      if (dlgCtx.mounted) Navigator.of(dlgCtx).pop();
                      await AppUpdaterService.installApk(downloadedApkPath!);
                    },
                    child: const Text('Buka Tetapan / Pasang'),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.state.palette;

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar with circular back button + centered title
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: p.card,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.line),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.chevron_left_rounded,
                        color: p.fg,
                        size: 22,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Info Modra',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: p.fg,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 36),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                children: [
                  // 1. App Identity Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: p.line),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: p.lineStrong),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            AppConstants.appIconAsset,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppConstants.appName,
                              style: TextStyle(
                                color: p.fg,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              '${AppConstants.appVersion} • android',
                              style: TextStyle(
                                color: p.fg3,
                                fontSize: 12.2,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. Unified Hero Video + Overlapping Profile Avatar + Social Circles Card
                  Container(
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: p.line),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Video + Overlapping avatar stack
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            SizedBox(
                              height: 198,
                              width: double.infinity,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Container(color: Colors.black),
                                  if (_videoReady && _videoCtrl != null)
                                    FittedBox(
                                      fit: BoxFit.cover,
                                      child: SizedBox(
                                        width: _videoCtrl!.value.size.width,
                                        height: _videoCtrl!.value.size.height,
                                        child: VideoPlayer(_videoCtrl!),
                                      ),
                                    )
                                  else
                                    const Center(
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white60,
                                      ),
                                    ),
                                  // Smooth fade into card surface at bottom
                                  Positioned(
                                    left: 0,
                                    right: 0,
                                    bottom: 0,
                                    height: 68,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            p.card.withValues(alpha: 0.0),
                                            p.card,
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              left: 16,
                              bottom: -24,
                              child: Container(
                                width: 66,
                                height: 66,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: p.card,
                                  border: Border.all(color: p.card, width: 3.5),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x40000000),
                                      blurRadius: 12,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: ClipOval(
                                  child: Image.asset(
                                    AppConstants.devProfileAsset,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                        // Creator name & subtitle
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppConstants.developerName,
                                style: TextStyle(
                                  color: p.fg,
                                  fontSize: 18.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Pembuat ${AppConstants.appName} • ${AppConstants.developerLocation}',
                                style: TextStyle(
                                  color: p.fg2,
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        // 4 circular social buttons (Telegram, TikTok pure glyph, GitHub, Discord — NO IG!)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _SocialCircle(
                                label: 'Telegram',
                                palette: p,
                                icon: Image.asset(
                                  AppConstants.telegramIconAsset,
                                  width: 22,
                                  height: 22,
                                  fit: BoxFit.contain,
                                ),
                                onTap: () => _openUrl(AppConstants.telegramUrl),
                              ),
                              _SocialCircle(
                                label: 'TikTok',
                                palette: p,
                                icon: Image.asset(
                                  AppConstants.tiktokBlackAsset,
                                  width: 22,
                                  height: 22,
                                  fit: BoxFit.contain,
                                ),
                                onTap: () => _openUrl(AppConstants.tiktokUrl),
                              ),
                              _SocialCircle(
                                label: 'GitHub',
                                palette: p,
                                icon: Image.asset(
                                  AppConstants.githubIconAsset,
                                  width: 22,
                                  height: 22,
                                  fit: BoxFit.contain,
                                ),
                                onTap: () => _openUrl(AppConstants.githubUrl),
                              ),
                              _SocialCircle(
                                label: 'Discord',
                                palette: p,
                                icon: Image.asset(
                                  AppConstants.discordIconAsset,
                                  width: 22,
                                  height: 22,
                                  fit: BoxFit.contain,
                                ),
                                onTap: () {
                                  Clipboard.setData(
                                    const ClipboardData(
                                      text: AppConstants.discordUsername,
                                    ),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Nama pengguna Discord "anipp7" disalin!',
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 3. PEMBARUAN section (matching Auvalys screenshot!)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
                    child: Text(
                      'Pembaruan',
                      style: TextStyle(
                        color: p.fg2,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IosInsetGroup(
                    palette: p,
                    children: [
                      IosSettingRow(
                        palette: p,
                        leading: IosRowIcon(
                          bgColor: p.card2,
                          child: _checkingUpdate
                              ? SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: p.fg,
                                  ),
                                )
                              : Icon(
                                  Icons.cloud_download_outlined,
                                  color: p.fg,
                                  size: 16,
                                ),
                        ),
                        title: 'Semak versi baharu',
                        subtitle: 'Versi semasa v${AppConstants.appVersion}',
                        showChevron: true,
                        onTap: _checkForUpdates,
                      ),
                    ],
                  ),

                  // 4. LAPORAN section (matching Auvalys screenshot!)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
                    child: Text(
                      'Laporan',
                      style: TextStyle(
                        color: p.fg2,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IosInsetGroup(
                    palette: p,
                    children: [
                      IosSettingRow(
                        palette: p,
                        leading: IosRowIcon(
                          bgColor: p.card2,
                          child: Icon(
                            Icons.error_outline_rounded,
                            color: p.fg,
                            size: 17,
                          ),
                        ),
                        title: 'Lapor masalah',
                        subtitle: 'Hantar gambar/video bug ke admin',
                        showChevron: true,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => BugReportScreen(state: widget.state),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),
                  Text(
                    'Modra v${AppConstants.appVersion} • Dibina dengan Antigravity & Gemini',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.fg3, fontSize: 11.2),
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

class _SocialCircle extends StatelessWidget {
  final String label;
  final Widget icon;
  final CfPalette palette;
  final VoidCallback onTap;

  const _SocialCircle({
    required this.label,
    required this.icon,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: palette.line),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x26000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: icon,
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              color: palette.fg2,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
