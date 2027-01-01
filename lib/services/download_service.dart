import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/addon_models.dart';
import '../models/app_models.dart';
import 'curseforge_service.dart';
import 'download_notification_service.dart';
import 'manifest_parser.dart';

class MinecraftLaunchException implements Exception {
  final String code;
  final String message;

  const MinecraftLaunchException({required this.code, required this.message});

  @override
  String toString() => message;
}

class DownloadService {
  final CurseForgeService _curseForge;
  final Dio _dio;
  final Map<String, CancelToken> _cancelTokens = {};
  final Map<String, int> _lastBytes = {};
  final Map<String, DateTime> _lastTick = {};
  final Map<String, DateTime> _lastNotifTick = {};

  DownloadService({
    required CurseForgeService curseForge,
    Dio? dio,
  })  : _curseForge = curseForge,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(minutes: 5),
                followRedirects: true,
              ),
            );

  Future<Directory> _baseDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'craftforge'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<Directory> downloadsDir() async {
    final base = await _baseDir();
    final dir = Directory(p.join(base.path, 'downloads'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<Directory> mergedDir() async {
    final base = await _baseDir();
    final dir = Directory(p.join(base.path, 'merged'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<File> _indexFile() async {
    final base = await _baseDir();
    return File(p.join(base.path, 'downloads.json'));
  }

  Future<List<DownloadRecord>> loadHistory() async {
    try {
      final f = await _indexFile();
      if (!await f.exists()) return <DownloadRecord>[];
      final raw = jsonDecode(await f.readAsString());
      if (raw is! List) return <DownloadRecord>[];
      final records = <DownloadRecord>[];
      for (final item in raw) {
        if (item is Map<String, dynamic>) {
          final rec = DownloadRecord.fromJson(item);
          if (rec.status == DownloadStatus.downloading) {
            records.add(rec.copyWith(status: DownloadStatus.cancelled));
          } else {
            records.add(rec);
          }
        }
      }
      return records;
    } catch (_) {
      return <DownloadRecord>[];
    }
  }

  Future<void> saveHistory(List<DownloadRecord> records) async {
    final f = await _indexFile();
    final payload = records.map((r) => r.toJson()).toList();
    await f.writeAsString(jsonEncode(payload));
  }

  String _safeFileName(String raw) {
    return raw.replaceAll(RegExp(r'[^a-zA-Z0-9._\- ]'), '_').trim();
  }

  Future<DownloadRecord> downloadAddonFile({
    required AddonItem addon,
    required AddonFile file,
    required String recordId,
    required void Function(DownloadRecord updated) onProgress,
  }) async {
    final dir = await downloadsDir();
    final safeName = _safeFileName(file.fileName);
    final savePath = p.join(dir.path, '${file.id}_$safeName');
    final cancelToken = CancelToken();
    _cancelTokens[recordId] = cancelToken;
    _lastBytes[recordId] = 0;
    _lastTick[recordId] = DateTime.now();

    var record = DownloadRecord(
      id: recordId,
      modId: addon.id,
      fileId: file.id,
      name: addon.name,
      fileName: file.fileName,
      localPath: savePath,
      edition: addon.edition,
      typeBadge: addon.typeBadge,
      logoUrl: addon.logoUrl,
      totalBytes: file.fileLength,
      receivedBytes: 0,
      speedBytesPerSec: 0,
      status: DownloadStatus.downloading,
      createdAt: DateTime.now(),
    );
    onProgress(record);
    await DownloadNotificationService.requestPermission();
    await DownloadNotificationService.updateProgress(
      recordId: recordId,
      title: addon.name,
      subtitle: 'Menyediakan muat turun...',
      progress: 0,
      indeterminate: true,
    );
    _lastNotifTick[recordId] = DateTime.now();

    try {
      final url = await _curseForge.resolveDownloadUrl(file);
      await _dio.download(
        url,
        savePath,
        cancelToken: cancelToken,
        options: Options(headers: _curseForge.cdnHeaders),
        deleteOnError: true,
        onReceiveProgress: (received, total) {
          final now = DateTime.now();
          final prevTick = _lastTick[recordId] ?? now;
          final elapsedMs = now.difference(prevTick).inMilliseconds;
          if (elapsedMs < 110 && received < (total > 0 ? total : file.fileLength)) {
            return;
          }
          final prevBytes = _lastBytes[recordId] ?? 0;
          final deltaBytes = received - prevBytes;
          final speed = elapsedMs > 0 ? (deltaBytes * 1000 / elapsedMs) : 0.0;
          _lastTick[recordId] = now;
          _lastBytes[recordId] = received;

          final resolvedTotal = total > 0
              ? total
              : (file.fileLength > 0 ? file.fileLength : received);
          record = record.copyWith(
            receivedBytes: received,
            totalBytes: resolvedTotal,
            speedBytesPerSec: speed < 0 ? 0 : speed,
          );
          onProgress(record);

          final lastNotif = _lastNotifTick[recordId] ?? now;
          final notifGapMs = now.difference(lastNotif).inMilliseconds;
          if (notifGapMs >= 280 || received >= resolvedTotal) {
            _lastNotifTick[recordId] = now;
            final pct = (record.progress * 100).round().clamp(0, 100);
            final mbSpeed = (record.speedBytesPerSec / (1024 * 1024))
                .toStringAsFixed(1);
            DownloadNotificationService.updateProgress(
              recordId: recordId,
              title: addon.name,
              subtitle:
                  '${formatBytes(received)} / ${formatBytes(resolvedTotal)} • $mbSpeed MB/s',
              progress: pct,
              indeterminate: resolvedTotal <= 0,
            );
          }
        },
      );

      final actualFile = File(savePath);
      final actualLen = await actualFile.exists() ? await actualFile.length() : record.totalBytes;
      final info = await ManifestParser.inspectFile(savePath);

      record = record.copyWith(
        receivedBytes: actualLen,
        totalBytes: actualLen,
        speedBytesPerSec: 0,
        status: DownloadStatus.completed,
        packSummary: info.summary,
      );
      onProgress(record);
      await DownloadNotificationService.complete(
        recordId: recordId,
        title: addon.name,
        subtitle: 'Muat turun selesai • ${formatBytes(actualLen)}',
      );
      return record;
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        record = record.copyWith(
          status: DownloadStatus.cancelled,
          speedBytesPerSec: 0,
          errorMessage: 'Muat turun dibatalkan.',
        );
        await DownloadNotificationService.dismiss(recordId);
      } else {
        final code = e.response?.statusCode;
        final errText = code == 401 || code == 403
            ? 'Muat turun ditolak oleh pelayan fail (HTTP $code).'
            : 'Muat turun gagal. Sila semak sambungan internet.';
        record = record.copyWith(
          status: DownloadStatus.failed,
          speedBytesPerSec: 0,
          errorMessage: errText,
        );
        await DownloadNotificationService.fail(
          recordId: recordId,
          title: addon.name,
          subtitle: errText,
        );
      }
      onProgress(record);
      return record;
    } catch (e) {
      record = record.copyWith(
        status: DownloadStatus.failed,
        speedBytesPerSec: 0,
        errorMessage: e.toString(),
      );
      await DownloadNotificationService.fail(
        recordId: recordId,
        title: addon.name,
        subtitle: e.toString(),
      );
      onProgress(record);
      return record;
    } finally {
      _cancelTokens.remove(recordId);
      _lastBytes.remove(recordId);
      _lastTick.remove(recordId);
      _lastNotifTick.remove(recordId);
    }
  }

  void cancelDownload(String recordId) {
    final token = _cancelTokens[recordId];
    if (token != null && !token.isCancelled) {
      token.cancel('Dibatalkan oleh pengguna');
    }
    DownloadNotificationService.dismiss(recordId);
  }

  Future<DownloadRecord?> importLocalFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return null;
    final picked = result.files.first;
    final srcPath = picked.path;
    if (srcPath == null) return null;

    const allowed = {'mcaddon', 'mcpack', 'mcworld', 'zip', 'jar'};
    final ext = p.extension(picked.name).replaceFirst('.', '').toLowerCase();
    if (!allowed.contains(ext)) {
      throw const FormatException(
        'Format tidak disokong. Pilih .mcaddon, .mcpack, .mcworld, .zip, atau .jar.',
      );
    }

    final dir = await downloadsDir();
    final safeName = _safeFileName(picked.name);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final destPath = p.join(dir.path, 'local_${stamp}_$safeName');
    await File(srcPath).copy(destPath);
    final size = await File(destPath).length();
    final info = await ManifestParser.inspectFile(destPath);

    return DownloadRecord(
      id: 'local_$stamp',
      modId: 0,
      fileId: 0,
      name: info.name,
      fileName: picked.name,
      localPath: destPath,
      edition: info.edition,
      typeBadge: info.kind,
      totalBytes: size,
      receivedBytes: size,
      speedBytesPerSec: 0,
      status: DownloadStatus.completed,
      createdAt: DateTime.now(),
      packSummary: info.summary,
    );
  }

  static const MethodChannel _mcChannel =
      MethodChannel('com.craftforge/minecraft_launcher');

  /// Opens a Bedrock addon/pack/world directly inside Minecraft Bedrock
  /// without displaying the Android share sheet chooser.
  Future<void> openInMinecraft(String filePath, {String? fileName}) async {
    final f = File(filePath);
    if (!await f.exists()) {
      throw const FileSystemException(
        'Fail tidak lagi wujud pada storan peranti.',
      );
    }
    if (!Platform.isAndroid) {
      await Share.shareXFiles([XFile(filePath)], subject: fileName);
      return;
    }
    try {
      await _mcChannel.invokeMethod<String>('openInMinecraft', {
        'filePath': filePath,
        'fileName': fileName ?? p.basename(filePath),
      });
    } on PlatformException catch (e) {
      throw MinecraftLaunchException(
        code: e.code,
        message: e.message ?? 'Gagal membuka Minecraft terus.',
      );
    }
  }

  Future<void> shareOrOpenFile(String filePath, {String? subject}) async {
    final f = File(filePath);
    if (!await f.exists()) {
      throw const FileSystemException('Fail tidak lagi wujud pada storan peranti.');
    }
    await Share.shareXFiles([XFile(filePath)], subject: subject);
  }

  Future<void> deleteLocalFile(String filePath) async {
    final f = File(filePath);
    if (await f.exists()) {
      await f.delete();
    }
  }

  Future<int> calculateStorageBytes() async {
    var total = 0;
    for (final dir in [await downloadsDir(), await mergedDir()]) {
      if (!await dir.exists()) continue;
      await for (final ent in dir.list(recursive: true, followLinks: false)) {
        if (ent is File) {
          total += await ent.length();
        }
      }
    }
    return total;
  }

  Future<void> clearAllLocalFiles() async {
    for (final dir in [await downloadsDir(), await mergedDir()]) {
      if (await dir.exists()) {
        await dir.delete(recursive: true);
        await dir.create(recursive: true);
      }
    }
  }
}
