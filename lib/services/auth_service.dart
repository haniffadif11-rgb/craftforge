import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:app_links/app_links.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/constants.dart';
import '../core/env_config.dart';
import '../models/app_models.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

class DeviceCodeSession {
  final String deviceCode;
  final String userCode;
  final String verificationUri;
  final int intervalSeconds;
  final int expiresInSeconds;

  const DeviceCodeSession({
    required this.deviceCode,
    required this.userCode,
    required this.verificationUri,
    required this.intervalSeconds,
    required this.expiresInSeconds,
  });
}

class PkcePair {
  final String verifier;
  final String challenge;
  final String state;

  const PkcePair({
    required this.verifier,
    required this.challenge,
    required this.state,
  });

  static PkcePair generate() {
    final rng = Random.secure();
    final verifierBytes = List<int>.generate(32, (_) => rng.nextInt(256));
    final verifier = base64UrlEncode(verifierBytes).replaceAll('=', '');
    final digest = sha256.convert(utf8.encode(verifier));
    final challenge = base64UrlEncode(digest.bytes).replaceAll('=', '');
    final stateBytes = List<int>.generate(16, (_) => rng.nextInt(256));
    final state = base64UrlEncode(stateBytes).replaceAll('=', '');
    return PkcePair(verifier: verifier, challenge: challenge, state: state);
  }
}

class AuthService {
  static const _sessionKey = 'craftforge_user_session_v1';
  static const _tokenKey = 'craftforge_oauth_token_v1';

  final FlutterSecureStorage _storage;
  final Dio _dio;
  final AppLinks _appLinks = AppLinks();

  AuthService({FlutterSecureStorage? storage, Dio? dio})
      : _storage = storage ?? const FlutterSecureStorage(),
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 20),
                headers: const {'Accept': 'application/json'},
              ),
            );

  static final RegExp gmailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@gmail\.com$',
    caseSensitive: false,
  );

  static bool isValidGmail(String email) => gmailRegex.hasMatch(email.trim());

  Future<UserProfile?> restoreSession() async {
    try {
      final raw = await _storage.read(key: _sessionKey);
      if (raw == null || raw.isEmpty) return null;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      return UserProfile.fromJson(data);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveSession(UserProfile profile, {String? token}) async {
    await _storage.write(key: _sessionKey, value: jsonEncode(profile.toJson()));
    if (token != null && token.isNotEmpty) {
      await _storage.write(key: _tokenKey, value: token);
    }
  }

  Future<void> signOut() async {
    await _storage.delete(key: _sessionKey);
    await _storage.delete(key: _tokenKey);
    if (Firebase.apps.isNotEmpty) {
      await FirebaseAuth.instance.signOut();
    }
    try {
      await GoogleSignIn().signOut();
    } catch (_) {
      // Ignore if not signed in via Google
    }
  }

  /// Real Google Sign-In backed by Firebase Auth.
  Future<UserProfile> signInWithGoogle() async {
    if (Firebase.apps.isEmpty) {
      throw const AuthException('Firebase belum dimulakan pada peranti ini.');
    }
    try {
      final googleSignIn = GoogleSignIn(
        scopes: const ['email', 'profile'],
        serverClientId: EnvConfig.googleServerClientId.isNotEmpty
            ? EnvConfig.googleServerClientId
            : null,
      );
      final account = await googleSignIn.signIn();
      if (account == null) {
        throw const AuthException('Log masuk Google dibatalkan.');
      }
      final auth = await account.authentication;
      final cred = GoogleAuthProvider.credential(
        accessToken: auth.accessToken,
        idToken: auth.idToken,
      );
      final userCred = await FirebaseAuth.instance.signInWithCredential(cred);
      final fbUser = userCred.user;
      if (fbUser == null) {
        throw const AuthException('Gagal mengesahkan akaun Google.');
      }
      final profile = UserProfile(
        uid: fbUser.uid,
        displayName: fbUser.displayName ?? account.displayName ?? 'Pengguna',
        email: fbUser.email ?? account.email,
        photoUrl: fbUser.photoURL ?? account.photoUrl,
        provider: AuthProviderType.google,
      );
      await _saveSession(profile);
      return profile;
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('Log masuk Google gagal: $e');
    }
  }

  /// Real GitHub OAuth2 Device Flow (requires zero client_secret on mobile).
  Future<DeviceCodeSession> startGithubDeviceFlow() async {
    if (!EnvConfig.hasGithubOAuth) {
      throw const AuthException(
        'Log masuk GitHub memerlukan GITHUB_OAUTH_CLIENT_ID pada binaan APK.',
      );
    }
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        'https://github.com/login/device/code',
        data: {
          'client_id': EnvConfig.githubOAuthClientId,
          'scope': 'read:user user:email',
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      final d = res.data ?? const {};
      final deviceCode = d['device_code'] as String?;
      final userCode = d['user_code'] as String?;
      if (deviceCode == null || userCode == null) {
        throw const AuthException('Respons kod GitHub tidak sah.');
      }
      return DeviceCodeSession(
        deviceCode: deviceCode,
        userCode: userCode,
        verificationUri:
            (d['verification_uri'] as String?) ?? 'https://github.com/login/device',
        intervalSeconds: (d['interval'] as num?)?.toInt() ?? 5,
        expiresInSeconds: (d['expires_in'] as num?)?.toInt() ?? 900,
      );
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('Gagal memulakan GitHub Device Flow: $e');
    }
  }

  Future<UserProfile> pollGithubDeviceFlow(
    DeviceCodeSession session, {
    required bool Function() isCancelled,
  }) async {
    final deadline =
        DateTime.now().add(Duration(seconds: session.expiresInSeconds));
    var waitSec = session.intervalSeconds.clamp(3, 15);

    while (DateTime.now().isBefore(deadline) && !isCancelled()) {
      await Future<void>.delayed(Duration(seconds: waitSec));
      if (isCancelled()) break;

      final res = await _dio.post<Map<String, dynamic>>(
        'https://github.com/login/oauth/access_token',
        data: {
          'client_id': EnvConfig.githubOAuthClientId,
          'device_code': session.deviceCode,
          'grant_type': 'urn:ietf:params:oauth:grant-type:device_code',
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );

      final d = res.data ?? const {};
      final accessToken = d['access_token'] as String?;
      if (accessToken != null && accessToken.isNotEmpty) {
        final userRes = await _dio.get<Map<String, dynamic>>(
          'https://api.github.com/user',
          options: Options(
            headers: {
              'Authorization': 'Bearer $accessToken',
              'Accept': 'application/vnd.github+json',
            },
          ),
        );
        final u = userRes.data ?? const {};
        final profile = UserProfile(
          uid: 'github:${u['id'] ?? ''}',
          displayName: (u['name'] as String?)?.isNotEmpty == true
              ? u['name'] as String
              : ((u['login'] as String?) ?? 'GitHub User'),
          email: (u['email'] as String?) ?? '',
          photoUrl: u['avatar_url'] as String?,
          provider: AuthProviderType.github,
        );
        await _saveSession(profile, token: accessToken);
        return profile;
      }

      final err = d['error'] as String?;
      if (err == 'slow_down') {
        waitSec += 5;
      } else if (err == 'expired_token' || err == 'access_denied') {
        throw const AuthException('Pengesahan GitHub dibatalkan atau tamat tempoh.');
      }
    }
    throw const AuthException('Log masuk GitHub dibatalkan.');
  }

  /// Real Discord OAuth2 Authorization Code + PKCE flow.
  Future<UserProfile> signInWithDiscord() async {
    if (!EnvConfig.hasDiscordOAuth) {
      throw const AuthException(
        'Log masuk Discord memerlukan DISCORD_OAUTH_CLIENT_ID pada binaan APK.',
      );
    }

    final pkce = PkcePair.generate();
    final authUri = Uri.https('discord.com', '/oauth2/authorize', {
      'response_type': 'code',
      'client_id': EnvConfig.discordOAuthClientId,
      'scope': 'identify email',
      'redirect_uri': AppConstants.oauthRedirectUri,
      'state': pkce.state,
      'code_challenge': pkce.challenge,
      'code_challenge_method': 'S256',
    });

    final completer = Completer<Uri>();
    final sub = _appLinks.uriLinkStream.listen((uri) {
      if (uri.scheme == 'craftforge' &&
          uri.host == 'oauth' &&
          !completer.isCompleted) {
        completer.complete(uri);
      }
    });

    try {
      final launched = await launchUrl(
        authUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        throw const AuthException('Tidak dapat membuka pelayar untuk Discord.');
      }

      final callback = await completer.future.timeout(
        const Duration(minutes: 3),
        onTimeout: () =>
            throw const AuthException('Pengesahan Discord tamat tempoh.'),
      );

      final returnedState = callback.queryParameters['state'];
      if (returnedState != pkce.state) {
        throw const AuthException('Pengesahan keselamatan (state) tidak sepadan.');
      }
      final code = callback.queryParameters['code'];
      if (code == null || code.isEmpty) {
        throw const AuthException('Kod pengesahan Discord tidak diterima.');
      }

      final tokenUrl = EnvConfig.oauthTokenExchangeUrl.isNotEmpty
          ? '${EnvConfig.oauthTokenExchangeUrl}/discord/token'
          : 'https://discord.com/api/oauth2/token';

      final tokenRes = await _dio.post<Map<String, dynamic>>(
        tokenUrl,
        data: {
          'client_id': EnvConfig.discordOAuthClientId,
          'grant_type': 'authorization_code',
          'code': code,
          'redirect_uri': AppConstants.oauthRedirectUri,
          'code_verifier': pkce.verifier,
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      final accessToken = tokenRes.data?['access_token'] as String?;
      if (accessToken == null || accessToken.isEmpty) {
        throw const AuthException('Token Discord tidak diterima.');
      }

      final meRes = await _dio.get<Map<String, dynamic>>(
        'https://discord.com/api/v10/users/@me',
        options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
      );
      final u = meRes.data ?? const {};
      final avatarHash = u['avatar'] as String?;
      final uid = '${u['id'] ?? ''}';
      final avatarUrl = (avatarHash != null && avatarHash.isNotEmpty)
          ? 'https://cdn.discordapp.com/avatars/$uid/$avatarHash.png'
          : null;

      final profile = UserProfile(
        uid: 'discord:$uid',
        displayName: (u['global_name'] as String?) ??
            (u['username'] as String?) ??
            'Discord User',
        email: (u['email'] as String?) ?? '',
        photoUrl: avatarUrl,
        provider: AuthProviderType.discord,
      );
      await _saveSession(profile, token: accessToken);
      return profile;
    } finally {
      await sub.cancel();
    }
  }

  /// Requests a real 6-digit OTP to a verified @gmail.com address.
  Future<void> requestGmailOtp({
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (!isValidGmail(normalized)) {
      throw const AuthException('Sila guna alamat e-mel @gmail.com yang sah.');
    }
    if (password.length < 6) {
      throw const AuthException(
        'Kata laluan mestilah sekurang-kurangnya 6 aksara.',
      );
    }
    if (!EnvConfig.hasOtpBackend) {
      throw const AuthException(
        'Pelayan OTP Gmail belum disambungkan (OTP_API_BASE_URL). Sila guna Log Masuk Google buat sementara waktu.',
      );
    }
    try {
      await _dio.post<Map<String, dynamic>>(
        '${EnvConfig.otpApiBaseUrl}/auth/gmail/request-otp',
        data: {'email': normalized, 'password': password},
      );
    } on DioException catch (e) {
      final msg = e.response?.data is Map
          ? (e.response!.data['error']?.toString() ?? 'Gagal menghantar kod OTP.')
          : 'Gagal menghantar kod OTP. Semak sambungan anda.';
      throw AuthException(msg);
    }
  }

  /// Verifies the real 6-digit OTP against the configured backend.
  Future<UserProfile> verifyGmailOtp({
    required String email,
    required String otp,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (otp.length != 6 || !RegExp(r'^\d{6}$').hasMatch(otp)) {
      throw const AuthException('Masukkan lengkap 6 digit kod OTP.');
    }
    if (!EnvConfig.hasOtpBackend) {
      throw const AuthException('Pelayan OTP Gmail belum disambungkan.');
    }
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '${EnvConfig.otpApiBaseUrl}/auth/gmail/verify-otp',
        data: {'email': normalized, 'otp': otp},
      );
      final data = res.data ?? const {};
      final customToken = data['firebaseCustomToken'] as String?;
      if (customToken != null &&
          customToken.isNotEmpty &&
          Firebase.apps.isNotEmpty) {
        final cred =
            await FirebaseAuth.instance.signInWithCustomToken(customToken);
        final fbUser = cred.user;
        if (fbUser != null) {
          final profile = UserProfile(
            uid: fbUser.uid,
            displayName: (data['displayName'] as String?) ??
                normalized.split('@').first,
            email: normalized,
            provider: AuthProviderType.gmailOtp,
          );
          await _saveSession(profile, token: data['accessToken'] as String?);
          return profile;
        }
      }
      final profile = UserProfile(
        uid: (data['uid'] as String?) ?? 'gmail:$normalized',
        displayName:
            (data['displayName'] as String?) ?? normalized.split('@').first,
        email: normalized,
        provider: AuthProviderType.gmailOtp,
      );
      await _saveSession(profile, token: data['accessToken'] as String?);
      return profile;
    } on DioException catch (e) {
      final msg = e.response?.data is Map
          ? (e.response!.data['error']?.toString() ?? 'Kod OTP tidak sah.')
          : 'Pengesahan OTP gagal. Sila cuba lagi.';
      throw AuthException(msg);
    }
  }
}
