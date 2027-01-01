import 'package:dio/dio.dart';

import '../core/constants.dart';
import '../core/env_config.dart';
import '../models/addon_models.dart';

class CurseForgeException implements Exception {
  final String message;
  const CurseForgeException(this.message);

  @override
  String toString() => message;
}

class CurseForgeService {
  final Dio _dio;

  CurseForgeService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppConstants.curseForgeBaseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 20),
                headers: const {'Accept': 'application/json'},
              ),
            );

  Map<String, String> get _authHeaders {
    if (!EnvConfig.hasCurseForgeKey) return const {};
    return {'x-api-key': EnvConfig.curseForgeApiKey};
  }

  /// Searches real addons/mods from CurseForge API v1 (no demo fallback).
  Future<List<AddonItem>> search({
    String query = '',
    MinecraftEdition? edition,
    AddonCategory category = AddonCategory.all,
    int pageIndex = 0,
    int pageSize = 20,
  }) async {
    if (!EnvConfig.hasCurseForgeKey) {
      throw const CurseForgeException(
        'Perkhidmatan carian belum diaktifkan pada binaan APK ini.',
      );
    }

    try {
      if (edition == null) {
        final results = await Future.wait([
          _searchEdition(
            MinecraftEdition.bedrock,
            query: query,
            category: category,
            pageIndex: pageIndex,
            pageSize: (pageSize / 2).ceil(),
          ),
          _searchEdition(
            MinecraftEdition.java,
            query: query,
            category: category,
            pageIndex: pageIndex,
            pageSize: (pageSize / 2).ceil(),
          ),
        ]);
        final merged = <AddonItem>[...results[0], ...results[1]];
        merged.sort((a, b) => b.downloadCount.compareTo(a.downloadCount));
        return merged;
      }

      return await _searchEdition(
        edition,
        query: query,
        category: category,
        pageIndex: pageIndex,
        pageSize: pageSize,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 403 || e.response?.statusCode == 401) {
        throw const CurseForgeException(
          'Akses katalog ditolak buat sementara waktu. Sila cuba lagi nanti.',
        );
      }
      throw const CurseForgeException(
        'Gagal menyambung ke pelayan. Sila semak sambungan internet anda.',
      );
    }
  }

  Future<List<AddonItem>> _searchEdition(
    MinecraftEdition edition, {
    required String query,
    required AddonCategory category,
    required int pageIndex,
    required int pageSize,
  }) async {
    final classId = _classIdFor(edition, category);
    if (category != AddonCategory.all && classId == null) {
      return <AddonItem>[];
    }

    final params = <String, dynamic>{
      'gameId': edition.gameId,
      'sortField': 2, // Popularity
      'sortOrder': 'desc',
      'index': pageIndex * pageSize,
      'pageSize': pageSize,
    };
    if (query.trim().isNotEmpty) {
      params['searchFilter'] = query.trim();
    }
    if (classId != null) {
      params['classId'] = classId;
    }

    final res = await _dio.get<Map<String, dynamic>>(
      '/mods/search',
      queryParameters: params,
      options: Options(headers: _authHeaders),
    );
    final raw = res.data?['data'] as List<dynamic>? ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map((j) => AddonItem.fromJson(j, edition))
        .toList();
  }

  int? _classIdFor(MinecraftEdition edition, AddonCategory category) {
    if (category == AddonCategory.all) return null;
    if (edition == MinecraftEdition.bedrock) {
      return switch (category) {
        AddonCategory.addons => AppConstants.bedrockAddonsClassId,
        AddonCategory.texture => AppConstants.bedrockTexturesClassId,
        AddonCategory.mods => null,
        AddonCategory.shaders => null,
        AddonCategory.all => null,
      };
    }
    return switch (category) {
      AddonCategory.mods => AppConstants.javaModsClassId,
      AddonCategory.texture => AppConstants.javaResourcePacksClassId,
      AddonCategory.shaders => AppConstants.javaShadersClassId,
      AddonCategory.addons => AppConstants.javaDataPacksClassId,
      AddonCategory.all => null,
    };
  }

  Future<List<AddonFile>> fetchFiles(int modId) async {
    if (!EnvConfig.hasCurseForgeKey) {
      throw const CurseForgeException('Perkhidmatan fail belum tersedia.');
    }
    final res = await _dio.get<Map<String, dynamic>>(
      '/mods/$modId/files',
      queryParameters: const {'pageSize': 20},
      options: Options(headers: _authHeaders),
    );
    final raw = res.data?['data'] as List<dynamic>? ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map((j) => AddonFile.fromJson(j, modId))
        .toList();
  }

  Future<String> resolveDownloadUrl(AddonFile file) async {
    if (file.downloadUrl != null && file.downloadUrl!.isNotEmpty) {
      return file.downloadUrl!;
    }
    final res = await _dio.get<Map<String, dynamic>>(
      '/mods/${file.modId}/files/${file.id}/download-url',
      options: Options(headers: _authHeaders),
    );
    final url = res.data?['data'] as String?;
    if (url == null || url.isEmpty) {
      throw const CurseForgeException(
        'Pautan muat turun tidak dibenarkan oleh penerbit fail ini.',
      );
    }
    return url;
  }

  Map<String, String> get cdnHeaders => _authHeaders;
}
