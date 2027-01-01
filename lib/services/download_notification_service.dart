import 'dart:io';

import 'package:flutter/services.dart';

/// Bridges Dart downloads to Android's native Chrome-style
/// `DownloadForegroundService` notification bar (no-op on non-Android/tests).
class DownloadNotificationService {
  static const MethodChannel _channel =
      MethodChannel('com.craftforge/download_service');

  static bool get _isSupported {
    try {
      return Platform.isAndroid;
    } catch (_) {
      return false;
    }
  }

  static void registerHandlers({
    required void Function(String recordId) onCancelFromNotification,
    required void Function() onOpenDownloadsTab,
  }) {
    if (!_isSupported) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onCancelFromNotification') {
        final args = call.arguments as Map<dynamic, dynamic>?;
        final recordId = args?['recordId'] as String?;
        if (recordId != null && recordId.isNotEmpty) {
          onCancelFromNotification(recordId);
        }
      } else if (call.method == 'onOpenDownloadsTab') {
        onOpenDownloadsTab();
      }
    });
  }

  static Future<void> requestPermission() async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<bool>('requestPermission');
    } catch (_) {
      // Safe fallback in environments without native channel
    }
  }

  static Future<void> updateProgress({
    required String recordId,
    required String title,
    required String subtitle,
    required int progress,
    bool indeterminate = false,
  }) async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('updateProgress', {
        'recordId': recordId,
        'title': title,
        'subtitle': subtitle,
        'progress': progress.clamp(0, 100),
        'indeterminate': indeterminate,
      });
    } catch (_) {}
  }

  static Future<void> complete({
    required String recordId,
    required String title,
    required String subtitle,
  }) async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('complete', {
        'recordId': recordId,
        'title': title,
        'subtitle': subtitle,
      });
    } catch (_) {}
  }

  static Future<void> fail({
    required String recordId,
    required String title,
    required String subtitle,
  }) async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('fail', {
        'recordId': recordId,
        'title': title,
        'subtitle': subtitle,
      });
    } catch (_) {}
  }

  static Future<void> dismiss(String recordId) async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('dismiss', {'recordId': recordId});
    } catch (_) {}
  }
}
