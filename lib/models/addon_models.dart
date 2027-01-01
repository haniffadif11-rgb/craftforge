enum MinecraftEdition { bedrock, java }

enum AddonCategory { all, addons, mods, texture, shaders }

extension MinecraftEditionExt on MinecraftEdition {
  String get label => this == MinecraftEdition.bedrock ? 'BEDROCK' : 'JAVA';
  String get shortName => this == MinecraftEdition.bedrock ? 'Bedrock' : 'Java';
  int get gameId => this == MinecraftEdition.bedrock ? 78022 : 432;
}

class AddonFile {
  final int id;
  final int modId;
  final String fileName;
  final String displayName;
  final int fileLength;
  final String? downloadUrl;
  final List<String> gameVersions;
  final DateTime? fileDate;

  const AddonFile({
    required this.id,
    required this.modId,
    required this.fileName,
    required this.displayName,
    required this.fileLength,
    required this.downloadUrl,
    required this.gameVersions,
    this.fileDate,
  });

  factory AddonFile.fromJson(Map<String, dynamic> json, int fallbackModId) {
    final versions = (json['gameVersions'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
    return AddonFile(
      id: (json['id'] as num?)?.toInt() ?? 0,
      modId: (json['modId'] as num?)?.toInt() ?? fallbackModId,
      fileName: (json['fileName'] as String?) ?? 'pack.zip',
      displayName: (json['displayName'] as String?) ??
          (json['fileName'] as String?) ??
          'Fail',
      fileLength: (json['fileLength'] as num?)?.toInt() ?? 0,
      downloadUrl: json['downloadUrl'] as String?,
      gameVersions: versions,
      fileDate: DateTime.tryParse((json['fileDate'] as String?) ?? ''),
    );
  }

  String get formattedSize => formatBytes(fileLength);
  String get primaryVersion => gameVersions.isNotEmpty ? gameVersions.first : 'Terkini';
}

class AddonItem {
  final int id;
  final MinecraftEdition edition;
  final int classId;
  final String name;
  final String summary;
  final String author;
  final String? logoUrl;
  final String? bannerUrl;
  final int downloadCount;
  final List<String> categories;
  final AddonFile? latestFile;
  final String? webUrl;
  final DateTime? dateModified;
  final List<String> modLoaders;

  const AddonItem({
    required this.id,
    required this.edition,
    required this.classId,
    required this.name,
    required this.summary,
    required this.author,
    this.logoUrl,
    this.bannerUrl,
    required this.downloadCount,
    required this.categories,
    this.latestFile,
    this.webUrl,
    this.dateModified,
    this.modLoaders = const [],
  });

  static String? _loaderNameFromId(int id) => switch (id) {
        1 => 'Forge',
        2 => 'Cauldron',
        3 => 'LiteLoader',
        4 => 'Fabric',
        5 => 'Quilt',
        6 => 'NeoForge',
        _ => null,
      };

  factory AddonItem.fromJson(
    Map<String, dynamic> json,
    MinecraftEdition edition,
  ) {
    final authors = (json['authors'] as List<dynamic>? ?? []);
    final authorName = authors.isNotEmpty
        ? ((authors.first as Map<String, dynamic>)['name'] as String? ?? 'Pembangun')
        : 'Pembangun';

    final logo = json['logo'] as Map<String, dynamic>?;
    final logoUrl = logo?['thumbnailUrl'] as String? ?? logo?['url'] as String?;

    final screenshots = (json['screenshots'] as List<dynamic>? ?? []);
    String? bannerUrl;
    if (screenshots.isNotEmpty) {
      final first = screenshots.first as Map<String, dynamic>;
      bannerUrl = first['url'] as String? ?? first['thumbnailUrl'] as String?;
    }
    bannerUrl ??= logo?['url'] as String?;

    final cats = (json['categories'] as List<dynamic>? ?? [])
        .map((c) => (c as Map<String, dynamic>)['name'] as String? ?? '')
        .where((s) => s.isNotEmpty)
        .toList();

    final latestFiles = (json['latestFiles'] as List<dynamic>? ?? []);
    final modId = (json['id'] as num?)?.toInt() ?? 0;
    final latest = latestFiles.isNotEmpty
        ? AddonFile.fromJson(latestFiles.first as Map<String, dynamic>, modId)
        : null;

    // Extract official CurseForge Java modLoaders from latestFilesIndexes & file gameVersions
    final detectedLoaders = <String>{};
    if (edition == MinecraftEdition.java) {
      final indexes = (json['latestFilesIndexes'] as List<dynamic>? ?? []);
      for (final idx in indexes) {
        if (idx is Map<String, dynamic>) {
          final ml = idx['modLoader'];
          if (ml is num) {
            final name = _loaderNameFromId(ml.toInt());
            if (name != null) detectedLoaders.add(name);
          }
        }
      }
      if (latest != null) {
        for (final v in latest.gameVersions) {
          final lower = v.toLowerCase();
          if (lower.contains('neoforge')) detectedLoaders.add('NeoForge');
          if (lower.contains('fabric')) detectedLoaders.add('Fabric');
          if (lower.contains('quilt')) detectedLoaders.add('Quilt');
          if (lower.contains('forge') && !lower.contains('neoforge')) {
            detectedLoaders.add('Forge');
          }
        }
      }
    }

    final links = json['links'] as Map<String, dynamic>?;

    return AddonItem(
      id: modId,
      edition: edition,
      classId: (json['classId'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? 'Tanpa Nama',
      summary: (json['summary'] as String?) ?? '',
      author: authorName,
      logoUrl: logoUrl,
      bannerUrl: bannerUrl,
      downloadCount: (json['downloadCount'] as num?)?.toInt() ?? 0,
      categories: cats,
      latestFile: latest,
      webUrl: links?['websiteUrl'] as String?,
      dateModified: DateTime.tryParse((json['dateModified'] as String?) ?? ''),
      modLoaders: detectedLoaders.toList(),
    );
  }

  String get formattedDownloads {
    if (downloadCount >= 1000000) {
      return '${(downloadCount / 1000000).toStringAsFixed(1)}M';
    }
    if (downloadCount >= 1000) {
      return '${(downloadCount / 1000).toStringAsFixed(1)}K';
    }
    return downloadCount.toString();
  }

  List<String> get displayLoaders {
    if (modLoaders.isNotEmpty) return modLoaders;
    return [typeBadge];
  }

  String get typeBadge {
    if (modLoaders.isNotEmpty) return modLoaders.first;
    if (latestFile != null) {
      for (final v in latestFile!.gameVersions) {
        final lower = v.toLowerCase();
        if (lower.contains('neoforge')) return 'NeoForge';
        if (lower.contains('fabric')) return 'Fabric';
        if (lower.contains('forge')) return 'Forge';
        if (lower.contains('quilt')) return 'Quilt';
      }
    }
    if (categories.isNotEmpty) return categories.first;
    return edition == MinecraftEdition.bedrock ? 'Addon' : 'Mod';
  }

  String get versionBadge => latestFile?.primaryVersion ?? 'Terkini';
}

String formatBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}
