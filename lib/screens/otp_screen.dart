import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../providers/app_state.dart';
import '../services/auth_service.dart';

/// 6-digit OTP verification screen matching `craftforge_try.html`.
class OtpScreen extends StatefulWidget {
  final AppState state;
  final String email;
  final String password;

  const OtpScreen({
    super.key,
    required this.state,
    required this.email,
    required this.password,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen>
    with SingleTickerProviderStateMixin {
  final _controllers = List.generate(6, (_) => TextEditingController());
  final _focusNodes = List.generate(6, (_) => FocusNode());
  late final AnimationController _shakeCtrl;

  Timer? _resendTimer;
  int _resendSeconds = 59;
  bool _verifying = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _startResendCountdown();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNodes[0].requestFocus();
    });
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = 59);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds -= 1);
      }
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _shakeCtrl.dispose();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _code => _controllers.map((c) => c.text.trim()).join();

  void _onDigitChanged(int idx, String raw) {
    final digitsOnly = raw.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length > 1) {
      for (var i = 0; i < 6; i++) {
        _controllers[i].text = i < digitsOnly.length ? digitsOnly[i] : '';
      }
      setState(() => _error = null);
      if (_code.length == 6) {
        FocusScope.of(context).unfocus();
        _verify();
      } else {
        final nextIdx = digitsOnly.length.clamp(0, 5);
        _focusNodes[nextIdx].requestFocus();
      }
      return;
    }

    _controllers[idx].text = digitsOnly;
    _controllers[idx].selection = TextSelection.fromPosition(
      TextPosition(offset: _controllers[idx].text.length),
    );
    setState(() => _error = null);
    if (_code.length == 6) {
      FocusScope.of(context).unfocus();
      _verify();
      return;
    }
    if (digitsOnly.isNotEmpty && idx < 5) {
      _focusNodes[idx + 1].requestFocus();
    } else if (digitsOnly.isEmpty && idx > 0) {
      _focusNodes[idx - 1].requestFocus();
    }
  }

  Future<void> _verify() async {
    if (_verifying) return;
    final otp = _code;
    if (otp.length != 6) {
      _triggerError('Masukkan lengkap 6 digit kod OTP.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      await widget.state.verifyGmailOtp(email: widget.email, otp: otp);
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on AuthException catch (e) {
      _triggerError(e.message);
    } catch (e) {
      _triggerError('Pengesahan gagal: $e');
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resend() async {
    if (_resendSeconds > 0 || _verifying) return;
    setState(() => _error = null);
    try {
      await widget.state.requestGmailOtp(
        email: widget.email,
        password: widget.password,
      );
      _startResendCountdown();
    } on AuthException catch (e) {
      _triggerError(e.message);
    }
  }

  void _triggerError(String message) {
    if (!mounted) return;
    setState(() => _error = message);
    _shakeCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.state.palette;
    final secs = _resendSeconds.toString().padLeft(2, '0');

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Exact HTML header: `‹ Tukar E-mel` | `Pengesahan`
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Text(
                      '‹ Tukar E-mel',
                      style: TextStyle(
                        color: p.accent,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Pengesahan',
                    style: TextStyle(
                      color: p.fg,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 88),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      children: [
                        Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            color: p.card,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: p.lineStrong),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.mail_outline_rounded,
                            color: p.fg,
                            size: 28,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Masukkan Kod OTP',
                          style: TextStyle(
                            color: p.fg,
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          'Kod pengesahan 6 digit telah dihantar ke',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: p.fg2, fontSize: 13),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.email,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: p.fg,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 22),
                        AnimatedBuilder(
                          animation: _shakeCtrl,
                          builder: (context, child) {
                            final dx = math.sin(_shakeCtrl.value * math.pi * 6) *
                                (1 - _shakeCtrl.value) *
                                8;
                            return Transform.translate(
                              offset: Offset(dx, 0),
                              child: child,
                            );
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: List.generate(6, (idx) {
                              final filled = _controllers[idx].text.isNotEmpty;
                              return SizedBox(
                                width: 48,
                                height: 56,
                                child: TextField(
                                  controller: _controllers[idx],
                                  focusNode: _focusNodes[idx],
                                  textAlign: TextAlign.center,
                                  keyboardType: TextInputType.number,
                                  maxLength: 6,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  style: TextStyle(
                                    color: p.fg,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  decoration: InputDecoration(
                                    counterText: '',
                                    filled: true,
                                    fillColor: filled ? p.card2 : p.card,
                                    contentPadding: EdgeInsets.zero,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(13),
                                      borderSide: BorderSide(
                                        color: _error != null
                                            ? p.danger
                                            : (filled
                                                ? p.accentBorder
                                                : p.line),
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(13),
                                      borderSide: BorderSide(
                                        color: _error != null
                                            ? p.danger
                                            : (filled
                                                ? p.accentBorder
                                                : p.line),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(13),
                                      borderSide: BorderSide(
                                        color: _error != null
                                            ? p.danger
                                            : p.accent,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                  onChanged: (v) => _onDigitChanged(idx, v),
                                ),
                              );
                            }),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: p.danger,
                              fontSize: 12.4,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        TextButton(
                          onPressed: _resendSeconds == 0 ? _resend : null,
                          child: Text(
                            _resendSeconds > 0
                                ? 'Hantar semula dalam 0:$secs'
                                : 'Hantar semula kod OTP',
                            style: TextStyle(
                              color: _resendSeconds == 0 ? p.accent : p.fg3,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        onPressed: _verifying ? null : _verify,
                        child: _verifying
                            ? SizedBox(
                                width: 19,
                                height: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: p.onAccent,
                                ),
                              )
                            : const Text(
                                'Sahkan Kod OTP',
                                style: TextStyle(
                                  fontSize: 14.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
