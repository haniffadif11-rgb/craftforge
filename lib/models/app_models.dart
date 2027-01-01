import 'addon_models.dart';

enum AuthProviderType { gmailOtp, google, github, discord }

extension AuthProviderTypeExt on AuthProviderType {
  String get label => switch (this) {
        AuthProviderType.gmailOtp => 'Gmail (OTP)',
        AuthProviderType.google => 'Google',
        AuthProviderType.github => 'GitHub',
        AuthProviderType.discord => 'Discord',
      };

  String get key => switch (this) {
        AuthProviderType.gmailOtp => 'gmail_otp',
        AuthProviderType.google => 'google',
        AuthProviderType.github => 'github',
        AuthProviderType.discord => 'discord',
      };
}

class UserProfile {
  final String uid;
  final String displayName;
  final String email;
  final String? photoUrl;
  final AuthProviderType provider;

  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.provider,
    this.photoUrl,
  });

  String get initial =>
      displayName.trim().isNotEmpty ? displayName.trim()[0].toUpperCase() : 'U';

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'displayName': displayName,
        'email': email,
        'photoUrl': photoUrl,
        'provider': provider.name,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final pName = json['provider'] as String? ?? 'google';
    final prov = AuthProviderType.values.firstWhere(
      (e) => e.name == pName,
      orElse: () => AuthProviderType.google,
    );
    return UserProfile(
      uid: (json['uid'] as String?) ?? '',
      displayName: (json['displayName'] as String?) ?? 'Pengguna',
      email: (json['email'] as String?) ?? '',
      photoUrl: json['photoUrl'] as String?,
      provider: prov,
    );
  }
}

enum DownloadStatus { downloading, completed, failed, cancelled }

class DownloadRecord {
  final String id;
  final int modId;
  final int fileId;
  final String name;
  final String fileName;
  final String localPath;
  final MinecraftEdition edition;
  final String typeBadge;
  final String? logoUrl;
  final int totalBytes;
  final int receivedBytes;
  final double speedBytesPerSec;
  final DownloadStatus status;
  final DateTime createdAt;
  final String? errorMessage;
  final String? packSummary;

  const DownloadRecord({
    required this.id,
    required this.modId,
    required this.fileId,
    required this.name,
    required this.fileName,
    required this.localPath,
    required this.edition,
    required this.typeBadge,
    this.logoUrl,
    required this.totalBytes,
    required this.receivedBytes,
    required this.speedBytesPerSec,
    required this.status,
    required this.createdAt,
    this.errorMessage,
    this.packSummary,
  });

  double get progress =>
      totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : 0.0;

  DownloadRecord copyWith({
    int? totalBytes,
    int? receivedBytes,
    double? speedBytesPerSec,
    DownloadStatus? status,
    String? errorMessage,
    String? packSummary,
    String? localPath,
  }) =>
      DownloadRecord(
        id: id,
        modId: modId,
        fileId: fileId,
        name: name,
        fileName: fileName,
        localPath: localPath ?? this.localPath,
        edition: edition,
        typeBadge: typeBadge,
        logoUrl: logoUrl,
        totalBytes: totalBytes ?? this.totalBytes,
        receivedBytes: receivedBytes ?? this.receivedBytes,
        speedBytesPerSec: speedBytesPerSec ?? this.speedBytesPerSec,
        status: status ?? this.status,
        createdAt: createdAt,
        errorMessage: errorMessage,
        packSummary: packSummary ?? this.packSummary,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'modId': modId,
        'fileId': fileId,
        'name': name,
        'fileName': fileName,
        'localPath': localPath,
        'edition': edition.name,
        'typeBadge': typeBadge,
        'logoUrl': logoUrl,
        'totalBytes': totalBytes,
        'receivedBytes': receivedBytes,
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
        'packSummary': packSummary,
      };

  factory DownloadRecord.fromJson(Map<String, dynamic> json) {
    return DownloadRecord(
      id: (json['id'] as String?) ?? '',
      modId: (json['modId'] as num?)?.toInt() ?? 0,
      fileId: (json['fileId'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? 'Fail',
      fileName: (json['fileName'] as String?) ?? '',
      localPath: (json['localPath'] as String?) ?? '',
      edition: (json['edition'] as String?) == 'java'
          ? MinecraftEdition.java
          : MinecraftEdition.bedrock,
      typeBadge: (json['typeBadge'] as String?) ?? '',
      logoUrl: json['logoUrl'] as String?,
      totalBytes: (json['totalBytes'] as num?)?.toInt() ?? 0,
      receivedBytes: (json['receivedBytes'] as num?)?.toInt() ?? 0,
      speedBytesPerSec: 0,
      status: DownloadStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => DownloadStatus.completed,
      ),
      createdAt:
          DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
      packSummary: json['packSummary'] as String?,
    );
  }
}

enum MergeMode { bundle, smart }

enum ConflictResolution { keepFirst, keepLast, skip }

class MergeReport {
  final String outputPath;
  final String outputName;
  final MinecraftEdition edition;
  final MergeMode mode;
  final int packCount;
  final int fileCount;
  final int sizeBytes;
  final List<String> resolvedConflicts;
  final List<String> warnings;
  final Map<String, String> generatedIds;

  const MergeReport({
    required this.outputPath,
    required this.outputName,
    required this.edition,
    required this.mode,
    required this.packCount,
    required this.fileCount,
    required this.sizeBytes,
    required this.resolvedConflicts,
    required this.warnings,
    required this.generatedIds,
  });
}

class BugReportEntry {
  final String id;
  final String category;
  final String title;
  final String reason;
  final List<String> attachmentPaths;
  final String appVersion;
  final String displayMode;
  final DateTime createdAt;
  final bool syncedToFirestore;

  const BugReportEntry({
    required this.id,
    required this.category,
    required this.title,
    required this.reason,
    required this.attachmentPaths,
    required this.appVersion,
    required this.displayMode,
    required this.createdAt,
    required this.syncedToFirestore,
  });
}
