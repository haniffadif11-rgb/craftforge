import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_theme.dart';
import '../core/constants.dart';
import '../providers/app_state.dart';
import '../services/auth_service.dart';
import '../widgets/edition_badge.dart';
import 'otp_screen.dart';

class LoginScreen extends StatefulWidget {
  final AppState state;

  const LoginScreen({super.key, required this.state});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _showEmailForm = false;
  bool _obscurePassword = true;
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
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top bar: Sun/Moon display mode toggle only
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: widget.state.toggleDisplayMode,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.line),
                    ),
                    alignment: Alignment.center,
                    child: SunMoonIcon(
                      showSun: !p.isLight,
                      color: p.fg,
                      size: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 26),
              // Minimal pure-black CraftForge icon
              Center(
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: p.lineStrong, width: 1.0),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    AppConstants.appIconAsset,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                AppConstants.appName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: p.fg,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.9,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'Hab sehenti untuk mencari, memuat turun, dan menggabungkan addon Bedrock serta mod Java kegemaran anda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: p.fg2,
                    fontSize: 13.8,
                    height: 1.48,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              if (_error != null) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: p.danger.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: p.danger.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: p.danger,
                      fontSize: 12.6,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
              // Real PNG OAuth Buttons
              _OAuthButton(
                label: 'Teruskan dengan Google',
                assetPath: AppConstants.googleIconAsset,
                palette: p,
                enabled: !busy,
                onTap: _handleGoogle,
              ),
              const SizedBox(height: 10),
              _OAuthButton(
                label: 'Teruskan dengan GitHub',
                assetPath: AppConstants.githubIconAsset,
                palette: p,
                invertForDark: true,
                enabled: !busy,
                onTap: _handleGithub,
              ),
              const SizedBox(height: 10),
              _OAuthButton(
                label: 'Teruskan dengan Discord',
                assetPath: AppConstants.discordIconAsset,
                palette: p,
                enabled: !busy,
                onTap: _handleDiscord,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: Divider(color: p.line)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'ATAU',
                      style: TextStyle(
                        color: p.fg3,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: p.line)),
                ],
              ),
              const SizedBox(height: 16),
              // Expandable Gmail (@gmail.com) + OTP button/form
              GestureDetector(
                onTap: busy
                    ? null
                    : () => setState(() {
                          _showEmailForm = !_showEmailForm;
                          _error = null;
                        }),
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: _showEmailForm ? p.card2 : p.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _showEmailForm ? p.lineStrong : p.line,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.mail_outline_rounded, color: p.fg, size: 19),
                      const SizedBox(width: 10),
                      Text(
                        'Log Masuk dengan E-mel (@gmail.com)',
                        style: TextStyle(
                          color: p.fg,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 280),
                sizeCurve: CfCurves.smoothOut,
                crossFadeState: _showEmailForm
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                firstChild: const SizedBox.shrink(),
                secondChild: Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        style: TextStyle(color: p.fg, fontSize: 14),
                        decoration: InputDecoration(
                          labelText: 'Alamat Gmail',
                          hintText: 'nama@gmail.com',
                          labelStyle: TextStyle(color: p.fg2, fontSize: 13),
                          hintStyle: TextStyle(color: p.fg3),
                          filled: true,
                          fillColor: p.bg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: p.line),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: p.line),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _passwordCtrl,
                        obscureText: _obscurePassword,
                        style: TextStyle(color: p.fg, fontSize: 14),
                        decoration: InputDecoration(
                          labelText: 'Kata Laluan',
                          hintText: 'Minimum 6 aksara',
                          labelStyle: TextStyle(color: p.fg2, fontSize: 13),
                          hintStyle: TextStyle(color: p.fg3),
                          filled: true,
                          fillColor: p.bg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: p.line),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: p.line),
                          ),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: p.fg3,
                              size: 19,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 46,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: p.accent,
                            foregroundColor: p.onAccent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: busy ? null : _handleEmailSubmit,
                          child: busy
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: p.onAccent,
                                  ),
                                )
                              : const Text(
                                  'Hantar Kod OTP',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'CraftForge v${AppConstants.appVersion}  •  Dibina oleh ${AppConstants.developerName}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: p.fg3,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OAuthButton extends StatelessWidget {
  final String label;
  final String assetPath;
  final CfPalette palette;
  final bool enabled;
  final bool invertForDark;
  final VoidCallback onTap;

  const _OAuthButton({
    required this.label,
    required this.assetPath,
    required this.palette,
    required this.enabled,
    required this.onTap,
    this.invertForDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Opacity(
      opacity: enabled ? 1.0 : 0.6,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.line, width: 1),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 21,
                height: 21,
                child: invertForDark && !p.isLight
                    ? ColorFiltered(
                        colorFilter: const ColorFilter.mode(
                          Colors.white,
                          BlendMode.srcIn,
                        ),
                        child: Image.asset(assetPath, fit: BoxFit.contain),
                      )
                    : Image.asset(assetPath, fit: BoxFit.contain),
              ),
              const SizedBox(width: 11),
              Text(
                label,
                style: TextStyle(
                  color: p.fg,
                  fontSize: 14.3,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
