import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_theme.dart';
import '../core/constants.dart';
import '../models/addon_models.dart';
import '../providers/app_state.dart';
import '../services/auth_service.dart';
import '../widgets/edition_badge.dart';
import 'otp_screen.dart';

/// LoginScreen matching `craftforge_try.html` exactly (no Guest, no Sun/Moon top button).
class LoginScreen extends StatefulWidget {
  final AppState state;

  const LoginScreen({super.key, required this.state});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _showEmailForm = false;
  bool _busyLocal = false;
  String? _error;

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _showError(String msg) {
    if (!mounted) return;
    setState(() => _error = msg);
  }

  Future<void> _handleGoogle() async {
    setState(() {
      _error = null;
      _busyLocal = true;
    });
    try {
      await widget.state.signInWithGoogle();
    } on AuthException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Log masuk Google gagal: $e');
    } finally {
      if (mounted) setState(() => _busyLocal = false);
    }
  }

  Future<void> _handleGithub() async {
    setState(() {
      _error = null;
      _busyLocal = true;
    });
    try {
      final session = await widget.state.startGithubDeviceFlow();
      if (!mounted) return;
      setState(() => _busyLocal = false);

      var cancelled = false;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) {
          final p = widget.state.palette;
          return AlertDialog(
            backgroundColor: p.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: p.lineStrong),
            ),
            title: Text(
              'Pengesahan GitHub',
              style: TextStyle(color: p.fg, fontWeight: FontWeight.w800),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Masukkan kod berikut di halaman pengesahan GitHub:',
                  style: TextStyle(color: p.fg2, fontSize: 13.5),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: p.bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.lineStrong),
                  ),
                  alignment: Alignment.center,
                  child: SelectableText(
                    session.userCode,
                    style: TextStyle(
                      color: p.fg,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 3.0,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: session.userCode),
                          );
                        },
                        icon: Icon(Icons.copy_rounded, size: 16, color: p.fg),
                        label: Text('Salin Kod', style: TextStyle(color: p.fg)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                        ),
                        onPressed: () async {
                          final uri = Uri.parse(session.verificationUri);
                          await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        },
                        child: const Text('Buka GitHub'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  cancelled = true;
                  Navigator.of(ctx).pop();
                },
                child: Text('Batal', style: TextStyle(color: p.danger)),
              ),
            ],
          );
        },
      );

      try {
        await widget.state.completeGithubDeviceFlow(
          session,
          isCancelled: () => cancelled,
        );
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      } on AuthException catch (e) {
        if (!cancelled) {
          if (mounted && Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
          _showError(e.message);
        }
      }
    } on AuthException catch (e) {
      _showError(e.message);
      if (mounted) setState(() => _busyLocal = false);
    } catch (e) {
      _showError('Log masuk GitHub gagal: $e');
      if (mounted) setState(() => _busyLocal = false);
    }
  }

  Future<void> _handleDiscord() async {
    setState(() {
      _error = null;
      _busyLocal = true;
    });
    try {
      await widget.state.signInWithDiscord();
    } on AuthException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Log masuk Discord gagal: $e');
    } finally {
      if (mounted) setState(() => _busyLocal = false);
    }
  }

  Future<void> _handleEmailSubmit() async {
    final email = _emailCtrl.text.trim().toLowerCase();
    final pass = _passwordCtrl.text;

    if (!AuthService.isValidGmail(email)) {
      _showError('Hanya alamat e-mel berakhiran @gmail.com dibenarkan.');
      return;
    }
    if (pass.length < 6) {
      _showError('Kata laluan mestilah sekurang-kurangnya 6 aksara.');
      return;
    }

    setState(() {
      _error = null;
      _busyLocal = true;
    });
    try {
      await widget.state.requestGmailOtp(email: email, password: pass);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => OtpScreen(
            state: widget.state,
            email: email,
            password: pass,
          ),
        ),
      );
    } on AuthException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Gagal menghantar OTP: $e');
    } finally {
      if (mounted) setState(() => _busyLocal = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.state.palette;
    final busy = _busyLocal || widget.state.isAuthBusy;

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 46,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top Hero (exact HTML structure: minimal cube, BEDROCK + JAVA badges, CraftForge, clean tagline)
                    Padding(
                      padding: const EdgeInsets.only(top: 26),
                      child: Column(
                        children: [
                          Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: p.lineStrong,
                                width: 1.0,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.asset(
                              AppConstants.appIconAsset,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              EditionBadge(
                                edition: MinecraftEdition.bedrock,
                                palette: p,
                              ),
                              const SizedBox(width: 6),
                              EditionBadge(
                                edition: MinecraftEdition.java,
                                palette: p,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            AppConstants.appName,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: p.fg,
                              fontSize: 29,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.8,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Text(
                              'Hab sehenti untuk mencari, memuat turun, dan menggabungkan addon Bedrock serta mod Java kegemaran anda.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: p.fg2,
                                fontSize: 13.2,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Bottom Login Stack (matches HTML order: inline email panel -> Teruskan dengan E-mel -> atau -> Google -> GitHub -> Discord)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_error != null) ...[
                            Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: p.danger.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: p.danger.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                _error!,
                                style: TextStyle(
                                  color: p.danger,
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                          AnimatedCrossFade(
                            duration: const Duration(milliseconds: 240),
                            sizeCurve: CfCurves.smoothOut,
                            crossFadeState: _showEmailForm
                                ? CrossFadeState.showSecond
                                : CrossFadeState.showFirst,
                            firstChild: const SizedBox.shrink(),
                            secondChild: Container(
                              margin: const EdgeInsets.only(bottom: 9),
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: p.card,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: p.line),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Log Masuk E-mel',
                                        style: TextStyle(
                                          color: p.fg,
                                          fontSize: 12.8,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: () => setState(() {
                                          _showEmailForm = false;
                                          _error = null;
                                        }),
                                        child: Text(
                                          'Tutup',
                                          style: TextStyle(
                                            color: p.fg3,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _emailCtrl,
                                    keyboardType: TextInputType.emailAddress,
                                    autocorrect: false,
                                    style: TextStyle(color: p.fg, fontSize: 13.5),
                                    decoration: InputDecoration(
                                      hintText: 'nama@gmail.com',
                                      hintStyle: TextStyle(color: p.fg3),
                                      filled: true,
                                      fillColor: p.bg,
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 11,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(11),
                                        borderSide: BorderSide(color: p.line),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(11),
                                        borderSide: BorderSide(color: p.line),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _passwordCtrl,
                                    obscureText: true,
                                    style: TextStyle(color: p.fg, fontSize: 13.5),
                                    decoration: InputDecoration(
                                      hintText: 'Kata laluan (min 6 aksara)',
                                      hintStyle: TextStyle(color: p.fg3),
                                      filled: true,
                                      fillColor: p.bg,
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 11,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(11),
                                        borderSide: BorderSide(color: p.line),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(11),
                                        borderSide: BorderSide(color: p.line),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 9),
                                  SizedBox(
                                    height: 42,
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: p.accent,
                                        foregroundColor: p.onAccent,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(11),
                                        ),
                                      ),
                                      onPressed:
                                          busy ? null : _handleEmailSubmit,
                                      child: busy
                                          ? SizedBox(
                                              width: 17,
                                              height: 17,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: p.onAccent,
                                              ),
                                            )
                                          : const Text(
                                              'Hantar Kod OTP',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: busy
                                ? null
                                : () => setState(() {
                                      _showEmailForm = !_showEmailForm;
                                      _error = null;
                                    }),
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                color: p.card,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(color: p.lineStrong),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.mail_outline_rounded,
                                    color: p.fg,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 9),
                                  Text(
                                    'Teruskan dengan E-mel',
                                    style: TextStyle(
                                      color: p.fg,
                                      fontSize: 13.8,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            child: Row(
                              children: [
                                Expanded(child: Divider(color: p.line)),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  child: Text(
                                    'atau',
                                    style: TextStyle(
                                      color: p.fg3,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Expanded(child: Divider(color: p.line)),
                              ],
                            ),
                          ),
                          _OAuthButton(
                            label: 'Teruskan dengan Google',
                            assetPath: AppConstants.googleIconAsset,
                            bg: Colors.white,
                            fg: const Color(0xFF111113),
                            border: const Color(0x22000000),
                            enabled: !busy,
                            onTap: _handleGoogle,
                          ),
                          const SizedBox(height: 9),
                          _OAuthButton(
                            label: 'Teruskan dengan GitHub',
                            assetPath: AppConstants.githubIconAsset,
                            bg: p.isLight ? Colors.white : const Color(0xFF18181B),
                            fg: p.isLight ? const Color(0xFF111113) : Colors.white,
                            border: p.isLight
                                ? const Color(0x1F000000)
                                : const Color(0x24FFFFFF),
                            invertIcon: !p.isLight,
                            enabled: !busy,
                            onTap: _handleGithub,
                          ),
                          const SizedBox(height: 9),
                          _OAuthButton(
                            label: 'Teruskan dengan Discord',
                            assetPath: AppConstants.discordIconAsset,
                            bg: p.isLight ? Colors.white : const Color(0xFF18181B),
                            fg: p.isLight ? const Color(0xFF111113) : Colors.white,
                            border: p.isLight
                                ? const Color(0x1F000000)
                                : const Color(0x24FFFFFF),
                            enabled: !busy,
                            onTap: _handleDiscord,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OAuthButton extends StatelessWidget {
  final String label;
  final String assetPath;
  final Color bg;
  final Color fg;
  final Color border;
  final bool invertIcon;
  final bool enabled;
  final VoidCallback onTap;

  const _OAuthButton({
    required this.label,
    required this.assetPath,
    required this.bg,
    required this.fg,
    required this.border,
    required this.enabled,
    required this.onTap,
    this.invertIcon = false,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.55,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: invertIcon
                    ? ColorFiltered(
                        colorFilter: const ColorFilter.mode(
                          Colors.white,
                          BlendMode.srcIn,
                        ),
                        child: Image.asset(assetPath, fit: BoxFit.contain),
                      )
                    : Image.asset(assetPath, fit: BoxFit.contain),
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontSize: 13.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
