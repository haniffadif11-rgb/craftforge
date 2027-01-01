import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../core/constants.dart';
import '../providers/app_state.dart';
import '../widgets/ios_settings_widgets.dart';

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
      appBar: AppBar(
        backgroundColor: p.bg,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: p.fg, size: 19),
        ),
        title: Text(
          'Info Aplikasi',
          style: TextStyle(
            color: p.fg,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 36),
          children: [
            // Non-stop silent looping intro video
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              height: 192,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(20),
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
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: p.line),
              ),
              child: Row(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: p.lineStrong, width: 1.4),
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
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Pembangun ${AppConstants.appName}  •  ${AppConstants.developerLocation}',
                          style: TextStyle(
                            color: p.fg2,
                            fontSize: 12.6,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Versi ${AppConstants.appVersion}',
                          style: TextStyle(
                            color: p.fg3,
                            fontSize: 11.8,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Media Sosial (Instagram removed per request; pure transparent TikTok glyph!)
            IosSectionHeader(title: 'Media Sosial', palette: p),
            IosInsetGroup(
              palette: p,
              children: [
                IosSettingRow(
                  palette: p,
                  leading: IosRowIcon(
                    bgColor: const Color(0xFF229ED9),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Image.asset(
                        AppConstants.telegramIconAsset,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  title: 'Telegram',
                  subtitle: AppConstants.telegramHandle,
                  showChevron: true,
                  onTap: () => _openUrl(AppConstants.telegramUrl),
                ),
                IosSettingRow(
                  palette: p,
                  leading: IosRowIcon(
                    bgColor: p.isLight ? Colors.white : Colors.black,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Image.asset(
                        p.isLight
                            ? AppConstants.tiktokBlackAsset
                            : AppConstants.tiktokWhiteAsset,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  title: 'TikTok',
                  subtitle: AppConstants.tiktokHandle,
                  showChevron: true,
                  onTap: () => _openUrl(AppConstants.tiktokUrl),
                ),
                IosSettingRow(
                  palette: p,
                  leading: IosRowIcon(
                    bgColor: const Color(0xFF18181B),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: ColorFiltered(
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
                  ),
                  title: 'GitHub',
                  subtitle: AppConstants.githubHandle,
                  showChevron: true,
                  onTap: () => _openUrl(AppConstants.githubUrl),
                ),
                IosSettingRow(
                  palette: p,
                  leading: IosRowIcon(
                    bgColor: const Color(0xFF5865F2),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Image.asset(
                        AppConstants.discordIconAsset,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  title: 'Discord',
                  subtitle: '${AppConstants.discordUsername}  (ketik untuk salin)',
                  trailing: Icon(Icons.copy_rounded, color: p.fg3, size: 17),
                  onTap: () {
                    Clipboard.setData(
                      const ClipboardData(text: AppConstants.discordUsername),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Nama pengguna Discord "anipp7" disalin!'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
