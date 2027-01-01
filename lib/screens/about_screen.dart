import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../core/constants.dart';
import '../providers/app_state.dart';
import '../widgets/ios_settings_widgets.dart';

/// AboutScreen matching `craftforge_try.html` (silent looping video, dev photo, transparent social icons without IG).
class AboutScreen extends StatefulWidget {
  final AppState state;

  const AboutScreen({super.key, required this.state});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  VideoPlayerController? _videoCtrl;
  bool _videoReady = false;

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

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.state.palette;

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Exact HTML header: `‹ Tetapan` | `Info Aplikasi`
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Text(
                      '‹ Tetapan',
                      style: TextStyle(
                        color: p.accent,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Info Aplikasi',
                    style: TextStyle(
                      color: p.fg,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 68),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  // Silent non-stop looping intro video
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                    height: 186,
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: p.lineStrong),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: (_videoReady && _videoCtrl != null)
                        ? FittedBox(
                            fit: BoxFit.cover,
                            child: SizedBox(
                              width: _videoCtrl!.value.size.width,
                              height: _videoCtrl!.value.size.height,
                              child: VideoPlayer(_videoCtrl!),
                            ),
                          )
                        : const Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white70,
                            ),
                          ),
                  ),
                  // Developer Profile Card
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.line),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: p.lineStrong, width: 1.2),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            AppConstants.devProfileAsset,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppConstants.developerName,
                                style: TextStyle(
                                  color: p.fg,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Pembangun ${AppConstants.appName} • ${AppConstants.developerLocation}',
                                style: TextStyle(color: p.fg2, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Media Sosial — transparent icons matching HTML (NO IG, pure transparent TikTok glyph!)
                  IosSectionHeader(title: 'Media Sosial', palette: p),
                  IosInsetGroup(
                    palette: p,
                    children: [
                      IosSettingRow(
                        palette: p,
                        leading: SizedBox(
                          width: 28,
                          height: 28,
                          child: Image.asset(
                            AppConstants.telegramIconAsset,
                            fit: BoxFit.contain,
                          ),
                        ),
                        title: 'Telegram',
                        subtitle: AppConstants.telegramHandle,
                        showChevron: true,
                        onTap: () => _openUrl(AppConstants.telegramUrl),
                      ),
                      IosSettingRow(
                        palette: p,
                        leading: SizedBox(
                          width: 28,
                          height: 28,
                          child: Image.asset(
                            p.isLight
                                ? AppConstants.tiktokBlackAsset
                                : AppConstants.tiktokWhiteAsset,
                            fit: BoxFit.contain,
                          ),
                        ),
                        title: 'TikTok',
                        subtitle: AppConstants.tiktokHandle,
                        showChevron: true,
                        onTap: () => _openUrl(AppConstants.tiktokUrl),
                      ),
                      IosSettingRow(
                        palette: p,
                        leading: SizedBox(
                          width: 28,
                          height: 28,
                          child: p.isLight
                              ? Image.asset(
                                  AppConstants.githubIconAsset,
                                  fit: BoxFit.contain,
                                )
                              : ColorFiltered(
                                  colorFilter: const ColorFilter.mode(
                                    Colors.white,
                                    BlendMode.srcIn,
                                  ),
                                  child: Image.asset(
                                    AppConstants.githubIconAsset,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                        ),
                        title: 'GitHub',
                        subtitle: AppConstants.githubHandle,
                        showChevron: true,
                        onTap: () => _openUrl(AppConstants.githubUrl),
                      ),
                      IosSettingRow(
                        palette: p,
                        leading: SizedBox(
                          width: 28,
                          height: 28,
                          child: Image.asset(
                            AppConstants.discordIconAsset,
                            fit: BoxFit.contain,
                          ),
                        ),
                        title: 'Discord',
                        subtitle: AppConstants.discordUsername,
                        showChevron: true,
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
                  const SizedBox(height: 18),
                  Text(
                    'CraftForge v${AppConstants.appVersion} • Android',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.fg3, fontSize: 11.5),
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
