import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../core/constants.dart';

class AppUpdateInfo {
  final String version;
  final String apkDownloadUrl;
  final String? expectedSha256;
  final int sizeBytes;
  final String releasePageUrl;

  const AppUpdateInfo({
    required this.version,
    required this.apkDownloadUrl,
    required this.sizeBytes,
    required this.releasePageUrl,
    this.expectedSha256,
  });
}

class AppUpdateException implements Exception {
  final String code;
  final String message;

  const AppUpdateException({required this.code, required this.message});

  @override
  String toString() => message;
}

class AppUpdaterService {
  AppUpdaterService._();

  static const MethodChannel _channel =
      MethodChannel('com.craftforge/app_updater');
  static const String _latestReleaseApi =
      'https://api.github.com/repos/haniffadif11-rgb/craftforge/releases/latest';
  static const String _fallbackReleasesPage =
      'https://github.com/haniffadif11-rgb/craftforge/releases';

  static final Set<String> _allowedHosts = {
    'github.com',
    'api.github.com',
    'objects.githubusercontent.com',
    'release-assets.githubusercontent.com',
  };

  static bool isTrustedGithubUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return false;
    return _allowedHosts.contains(uri.host.toLowerCase());
  }

  static Future<AppUpdateInfo?> checkForUpdate({Dio? dio}) async {
    final client = dio ??
        Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 20),
          ),
        );
    final res = await client.get<Map<String, dynamic>>(
      _latestReleaseApi,
      options: Options(headers: const {'Accept': 'application/vnd.github+json'}),
    );
    final data = res.data ?? const {};
    final tag = (data['tag_name'] as String?) ?? '';
    final latest = tag.replaceFirst(RegExp(r'^v'), '').trim();
    if (latest.isEmpty || compareVersions(latest, AppConstants.appVersion) <= 0) {
      return null;
    }

    final rawPage = (data['html_url'] as String?) ?? _fallbackReleasesPage;
    final pageUrl =
        isTrustedGithubUrl(rawPage) ? rawPage : _fallbackReleasesPage;

    final assets = data['assets'];
    if (assets is! List) return null;

    Map<String, dynamic>? apkAsset;
    Map<String, dynamic>? shaAsset;
    for (final item in assets) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      final name = (map['name'] as String? ?? '').toLowerCase();
      if (name == 'modra-release.apk' || name.endsWith('.apk')) {
        apkAsset ??= map;
      } else if (name.endsWith('.apk.sha256')) {
        shaAsset ??= map;
      }
    }
    if (apkAsset == null) return null;

    final downloadUrl = apkAsset['browser_download_url'] as String? ?? '';
    if (!isTrustedGithubUrl(downloadUrl)) {
      throw const AppUpdateException(
        code: 'untrusted_url',
        message: 'Pautan APK tidak datang daripada sumber GitHub rasmi.',
      );
    }

    String? sha256Hex;
    final digest = apkAsset['digest'] as String?;
    if (digest != null && digest.toLowerCase().startsWith('sha256:')) {
      sha256Hex = digest.substring(7).trim().toLowerCase();
    } else if (shaAsset != null) {
      final shaUrl = shaAsset['browser_download_url'] as String? ?? '';
      if (isTrustedGithubUrl(shaUrl)) {
        try {
          final shaRes = await client.get<String>(shaUrl);
          final firstToken =
              (shaRes.data ?? '').trim().split(RegExp(r'\s+')).first;
          if (RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(firstToken)) {
            sha256Hex = firstToken.toLowerCase();
          }
        } catch (_) {
          // Optional checksum fetch fallback
        }
      }
    }

    return AppUpdateInfo(
      version: latest,
      apkDownloadUrl: downloadUrl,
      sizeBytes: (apkAsset['size'] as num?)?.toInt() ?? 0,
      releasePageUrl: pageUrl,
      expectedSha256: sha256Hex,
    );
  }

  static Future<bool> canInstallPackages() async {
    if (!Platform.isAndroid) return false;
    final allowed = await _channel.invokeMethod<bool>('canInstallPackages');
    return allowed ?? false;
  }

  static Future<void> openInstallPermissionSettings() async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod<void>('openInstallPermissionSettings');
  }

  static Future<String> downloadAndVerifyApk({
    required AppUpdateInfo info,
    required CancelToken cancelToken,
    required void Function(int received, int total) onProgress,
  }) async {
    if (!Platform.isAndroid) {
      throw const AppUpdateException(
        code: 'unsupported',
        message: 'Pemasangan APK dalam aplikasi hanya disokong pada Android.',
      );
    }
    if (!isTrustedGithubUrl(info.apkDownloadUrl)) {
      throw const AppUpdateException(
        code: 'untrusted_url',
        message: 'Pautan kemas kini disekat demi keselamatan.',
      );
    }

    final updatesPath = await _channel.invokeMethod<String>('getCacheUpdatesDir');
    if (updatesPath == null || updatesPath.isEmpty) {
      throw const AppUpdateException(
        code: 'dir_error',
        message: 'Tidak dapat menyediakan folder kemas kini.',
      );
    }

    final safeVersion =
        info.version.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final apkFile = File(p.join(updatesPath, 'Modra-v$safeVersion.apk'));

    // Clean stale APK files from previous updates
    final dir = Directory(updatesPath);
    if (await dir.exists()) {
      await for (final ent in dir.list()) {
        if (ent is File && ent.path != apkFile.path) {
          try {
            await ent.delete();
          } catch (_) {}
        }
      }
    }

    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(minutes: 10),
        followRedirects: true,
      ),
    );

    await dio.download(
      info.apkDownloadUrl,
      apkFile.path,
      cancelToken: cancelToken,
      deleteOnError: true,
      onReceiveProgress: (received, total) {
        final effectiveTotal = total > 0 ? total : info.sizeBytes;
        onProgress(received, effectiveTotal);
      },
    );

    // Verify SHA-256 digest when provided by GitHub Release metadata
    if (info.expectedSha256 != null && info.expectedSha256!.length == 64) {
      final digest = await sha256.bind(apkFile.openRead()).first;
      if (digest.toString().toLowerCase() != info.expectedSha256!.toLowerCase()) {
        if (await apkFile.exists()) await apkFile.delete();
        throw const AppUpdateException(
          code: 'checksum_mismatch',
          message:
              'Fail kemas kini gagal pengesahan SHA-256 dan dipadam demi keselamatan.',
        );
      }
    }

    return apkFile.path;
  }

  static Future<void> installApk(String apkPath) async {
    try {
      await _channel.invokeMethod<bool>('installApk', {'filePath': apkPath});
    } on PlatformException catch (e) {
      throw AppUpdateException(
        code: e.code,
        message: e.message ?? 'Gagal memulakan pemasangan kemas kini.',
      );
    }
  }

  static int compareVersions(String a, String b) {
    final pa = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final pb = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (var i = 0; i < 3; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }
}
