import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/env_config.dart';
import '../models/app_models.dart';

class FirestoreService {
  FirebaseFirestore get _db => FirebaseFirestore.instanceFor(
        app: Firebase.app(),
        databaseId: EnvConfig.firestoreDatabaseId,
      );

  bool get _hasFirebaseUser =>
      Firebase.apps.isNotEmpty && FirebaseAuth.instance.currentUser != null;

  void _logError(Object error, String operationType, String path) {
    final user = Firebase.apps.isNotEmpty ? FirebaseAuth.instance.currentUser : null;
    final info = {
      'error': error.toString(),
      'operationType': operationType,
      'path': path,
      'authInfo': {
        'userId': user?.uid,
        'emailVerified': user?.emailVerified ?? false,
      },
    };
    debugPrint('FirestoreErrorInfo: ${jsonEncode(info)}');
  }

  Future<void> upsertUserProfile({
    required UserProfile profile,
    required AppDisplayMode displayMode,
    required AppAccentStyle accentStyle,
  }) async {
    if (!_hasFirebaseUser) return;
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final userRef = _db.collection('users').doc(uid);
    final privRef = _db.collection('users_private').doc(uid);

    try {
      final snap = await userRef.get();
      final now = FieldValue.serverTimestamp();
      final photoUrl = (profile.photoUrl != null &&
              profile.photoUrl!.startsWith('https://'))
          ? profile.photoUrl!
          : '';
      if (!snap.exists) {
        await userRef.set({
          'uid': uid,
          'displayName': profile.displayName.isEmpty
              ? 'Pengguna'
              : profile.displayName.substring(
                  0,
                  profile.displayName.length.clamp(0, 100),
                ),
          'photoUrl': photoUrl,
          'provider': profile.provider.key,
          'role': 'user',
          'createdAt': now,
          'updatedAt': now,
        });
      } else {
        await userRef.update({
          'displayName': profile.displayName.isEmpty
              ? 'Pengguna'
              : profile.displayName.substring(
                  0,
                  profile.displayName.length.clamp(0, 100),
                ),
          'photoUrl': photoUrl,
          'updatedAt': now,
        });
      }

      await privRef.set({
        'uid': uid,
        'email': profile.email,
        'themeMode': displayMode.name,
        'accentStyle': accentStyle.name,
        'updatedAt': now,
      });
    } catch (e) {
      _logError(e, 'write', 'users/$uid');
    }
  }

  Future<void> syncPreferences({
    required AppDisplayMode displayMode,
    required AppAccentStyle accentStyle,
    String email = '',
  }) async {
    if (!_hasFirebaseUser) return;
    final uid = FirebaseAuth.instance.currentUser!.uid;
    try {
      await _db.collection('users_private').doc(uid).set({
        'uid': uid,
        'email': email,
        'themeMode': displayMode.name,
        'accentStyle': accentStyle.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      _logError(e, 'write', 'users_private/$uid');
    }
  }

  Future<void> recordMergeHistory(MergeReport report) async {
    if (!_hasFirebaseUser) return;
    final uid = FirebaseAuth.instance.currentUser!.uid;
    try {
      await _db.collection('merge_history').add({
        'ownerId': uid,
        'outputName': report.outputName.substring(
          0,
          report.outputName.length.clamp(0, 180),
        ),
        'edition': report.edition.name,
        'mode': report.mode.name,
        'packCount': report.packCount.clamp(2, 100),
        'fileCount': report.fileCount.clamp(0, 50000),
        'sizeBytes': report.sizeBytes.clamp(0, 2147483647),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      _logError(e, 'create', 'merge_history');
    }
  }

  /// Submits a real bug report to `craftforge-db/bug_reports` for the Admin App.
  Future<String?> submitBugReport({
    required String reporterName,
    required String category,
    required String title,
    required String reason,
    required List<String> attachmentNames,
    required AppDisplayMode displayMode,
  }) async {
    if (!_hasFirebaseUser) return null;
    final uid = FirebaseAuth.instance.currentUser!.uid;
    try {
      final safeAttachments = attachmentNames
          .take(3)
          .map((n) => n.trim())
          .where((n) => n.isNotEmpty)
          .map((n) => n.length > 255 ? n.substring(0, 255) : n)
          .toList();

      final doc = await _db.collection('bug_reports').add({
        'ownerId': uid,
        'reporterName': reporterName.isEmpty
            ? 'Pengguna'
            : reporterName.substring(0, reporterName.length.clamp(0, 100)),
        'category': category,
        'title': title.substring(0, title.length.clamp(0, 160)),
        'reason': reason.substring(0, reason.length.clamp(0, 3000)),
        'attachmentNames': safeAttachments,
        'appVersion': AppConstants.appVersion,
        'displayMode': displayMode.name,
        'status': 'menunggu',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return doc.id;
    } catch (e) {
      _logError(e, 'create', 'bug_reports');
      rethrow;
    }
  }

  /// Lists only the signed-in user's own bug reports (matches Firestore rules).
  Future<List<Map<String, dynamic>>> fetchMyBugReports() async {
    if (!_hasFirebaseUser) return const [];
    final uid = FirebaseAuth.instance.currentUser!.uid;
    try {
      final snap = await _db
          .collection('bug_reports')
          .where('ownerId', isEqualTo: uid)
          .limit(20)
          .get();
      return snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    } catch (e) {
      _logError(e, 'list', 'bug_reports');
      return const [];
    }
  }
}
