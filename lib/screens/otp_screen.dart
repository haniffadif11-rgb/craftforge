import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../providers/app_state.dart';
import '../services/auth_service.dart';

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
  int _resendSeconds = 60;
  bool _verifying = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _startResendCountdown();
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = 60);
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
      // Handle pasting full OTP code
      for (var i = 0; i < 6; i++) {
        _controllers[i].text = i < digitsOnly.length ? digitsOnly[i] : '';
      }
      final nextIdx = digitsOnly.length.clamp(0, 5);
      _focusNodes[nextIdx].requestFocus();
      if (_code.length == 6) _verify();
      setState(() => _error = null);
      return;
    }

    _controllers[idx].text = digitsOnly;
    _controllers[idx].selection = TextSelection.fromPosition(
      TextPosition(offset: _controllers[idx].text.length),
    );
    if (digitsOnly.isNotEmpty && idx < 5) {
      _focusNodes[idx + 1].requestFocus();
    } else if (digitsOnly.isEmpty && idx > 0) {
      _focusNodes[idx - 1].requestFocus();
    }
    setState(() => _error = null);
    if (_code.length == 6) _verify();
  }

  Future<void> _verify() async {
    final otp = _code;
    if (otp.length != 6) {
      _triggerError('Masukkan lengkap 6 digit kod OTP.');
      return;
    }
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

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: p.fg, size: 19),
        ),
        title: Text(
          'Pengesahan OTP',
          style: TextStyle(
            color: p.fg,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Masukkan Kod 6 Digit',
                style: TextStyle(
                  color: p.fg,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Kami telah menghantar kod pengesahan ke ${widget.email}. Semak peti masuk atau folder spam anda.',
                style: TextStyle(
                  color: p.fg2,
                  fontSize: 13.8,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 28),
              AnimatedBuilder(
                animation: _shakeCtrl,
                builder: (context, child) {
                  final dx =
                      math.sin(_shakeCtrl.value * math.pi * 6) *
                      (1 - _shakeCtrl.value) *
                      10;
                  return Transform.translate(offset: Offset(dx, 0), child: child);
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(6, (idx) {
                    return SizedBox(
                      width: 48,
                      height: 58,
                      child: KeyboardListener(
                        focusNode: FocusNode(),
                        onKeyEvent: (ev) {
                          if (ev is KeyDownEvent &&
                              ev.logicalKey == LogicalKeyboardKey.backspace &&
                              _controllers[idx].text.isEmpty &&
                              idx > 0) {
                            _focusNodes[idx - 1].requestFocus();
                          }
                        },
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
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            filled: true,
                            fillColor: p.card,
                            contentPadding: EdgeInsets.zero,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: _error != null ? p.danger : p.line,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: _error != null ? p.danger : p.line,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: _error != null ? p.danger : p.accent,
                                width: 1.6,
                              ),
                            ),
                          ),
                          onChanged: (v) => _onDigitChanged(idx, v),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: p.danger,
                    fontSize: 12.8,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 26),
              SizedBox(
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _verifying ? null : _verify,
                  child: _verifying
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: p.onAccent,
                          ),
                        )
                      : const Text(
                          'Sahkan & Log Masuk',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: TextButton(
                  onPressed: _resendSeconds == 0 ? _resend : null,
                  child: Text(
                    _resendSeconds > 0
                        ? 'Hantar semula kod dalam ${_resendSeconds}s'
                        : 'Hantar semula kod OTP',
                    style: TextStyle(
                      color: _resendSeconds == 0 ? p.fg : p.fg3,
                      fontWeight: FontWeight.w700,
                    ),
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
