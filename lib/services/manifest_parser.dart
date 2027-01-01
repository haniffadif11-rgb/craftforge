import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;

import '../models/addon_models.dart';

class ParsedPackInfo {
  final MinecraftEdition edition;
  final String kind;
  final String name;
  final List<String> uuids;
  final String? version;
  final bool hasBehavior;
  final bool hasResource;
  final bool hasScript;
  final int entryCount;

  const ParsedPackInfo({
    required this.edition,
    required this.kind,
    required this.name,
    required this.uuids,
    this.version,
    this.hasBehavior = false,
    this.hasResource = false,
    this.hasScript = false,
    this.entryCount = 0,
  });

  String get summary {
    final parts = <String>[kind];
    if (version != null && version!.isNotEmpty) parts.add('v$version');
    if (entryCount > 0) parts.add('$entryCount fail');
    return parts.join(' • ');
  }
}

class ManifestParser {
  ManifestParser._();

  static Future<ParsedPackInfo> inspectFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      return ParsedPackInfo(
        edition: _guessEditionByExt(filePath),
        kind: 'Fail tidak dijumpai',
        name: p.basenameWithoutExtension(filePath),
        uuids: const [],
      );
    }
    final bytes = await file.readAsBytes();
    return inspectBytes(bytes, p.basename(filePath));
  }

  static ParsedPackInfo inspectBytes(Uint8List bytes, String fileName) {
    final fallbackEdition = _guessEditionByExt(fileName);
    final baseName = p.basenameWithoutExtension(fileName);

    Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      return ParsedPackInfo(
        edition: fallbackEdition,
        kind: fallbackEdition == MinecraftEdition.java ? 'Java Fail' : 'Bedrock Fail',
        name: baseName,
        uuids: const [],
      );
    }

    final names = archive.files
        .where((f) => f.isFile)
        .map((f) => f.name.replaceAll('\\', '/'))
        .toList();

    // 1. Check Java mod metadata first
    for (final f in archive.files) {
      if (!f.isFile) continue;
      final norm = f.name.replaceAll('\\', '/');
      if (norm == 'fabric.mod.json') {
        final json = _safeDecodeJson(_readText(f));
        return ParsedPackInfo(
          edition: MinecraftEdition.java,
          kind: 'Fabric Mod',
          name: (json?['name'] as String?) ?? baseName,
          uuids: [if (json?['id'] is String) json!['id'] as String],
          version: json?['version'] as String?,
          entryCount: names.length,
        );
      }
      if (norm == 'META-INF/neoforge.mods.toml') {
        final txt = _readText(f);
        return ParsedPackInfo(
          edition: MinecraftEdition.java,
          kind: 'NeoForge Mod',
          name: _tomlValue(txt, 'displayName') ?? baseName,
          uuids: [if (_tomlValue(txt, 'modId') != null) _tomlValue(txt, 'modId')!],
          version: _tomlValue(txt, 'version'),
          entryCount: names.length,
        );
      }
      if (norm == 'META-INF/mods.toml') {
        final txt = _readText(f);
        return ParsedPackInfo(
          edition: MinecraftEdition.java,
          kind: 'Forge Mod',
          name: _tomlValue(txt, 'displayName') ?? baseName,
          uuids: [if (_tomlValue(txt, 'modId') != null) _tomlValue(txt, 'modId')!],
          version: _tomlValue(txt, 'version'),
          entryCount: names.length,
        );
      }
    }

    // 2. Check Bedrock manifest.json (direct or nested)
    var hasBp = false;
    var hasRp = false;
    var hasScript = false;
    final foundUuids = <String>[];
    String? detectedName;
    String? detectedVersion;

    void inspectManifestText(String raw) {
      final json = _safeDecodeJson(raw);
      if (json == null) return;
      final header = json['header'] as Map<String, dynamic>?;
      if (header != null) {
        final u = header['uuid'];
        if (u is String && u.isNotEmpty) foundUuids.add(u);
        detectedName ??= header['name'] as String?;
        final ver = header['version'];
        if (ver is List && ver.isNotEmpty) {
          detectedVersion ??= ver.join('.');
        } else if (ver is String) {
          detectedVersion ??= ver;
        }
      }
      final modules = json['modules'] as List<dynamic>? ?? const [];
      for (final m in modules) {
        if (m is Map<String, dynamic>) {
          final type = (m['type'] as String? ?? '').toLowerCase();
          if (type == 'data') hasBp = true;
          if (type == 'resources') hasRp = true;
          if (type == 'script') {
            hasScript = true;
            hasBp = true;
          }
          final mu = m['uuid'];
          if (mu is String && mu.isNotEmpty) foundUuids.add(mu);
        }
      }
    }

    for (final f in archive.files) {
      if (!f.isFile) continue;
      final norm = f.name.replaceAll('\\', '/').toLowerCase();
      if (norm == 'manifest.json' || norm.endsWith('/manifest.json')) {
        inspectManifestText(_readText(f));
      } else if (norm.endsWith('.mcpack')) {
        try {
          final nested = ZipDecoder().decodeBytes(f.content);
          for (final nf in nested.files) {
            if (!nf.isFile) continue;
            final nnorm = nf.name.replaceAll('\\', '/').toLowerCase();
            if (nnorm == 'manifest.json' || nnorm.endsWith('/manifest.json')) {
              inspectManifestText(_readText(nf));
            }
          }
        } catch (_) {
          // Ignore malformed nested pack
        }
      }
    }

    if (hasBp || hasRp || foundUuids.isNotEmpty) {
      final kind = hasBp && hasRp
          ? 'Addon (BP + RP)'
          : hasScript
              ? 'Behavior + Script Pack'
              : hasBp
                  ? 'Behavior Pack'
                  : 'Resource Pack';
      return ParsedPackInfo(
        edition: MinecraftEdition.bedrock,
        kind: kind,
        name: _cleanPackName(detectedName, baseName),
        uuids: foundUuids,
        version: detectedVersion,
        hasBehavior: hasBp,
        hasResource: hasRp,
        hasScript: hasScript,
        entryCount: names.length,
      );
    }

    // 3. Check Java pack.mcmeta (Resource Pack / Data Pack)
    for (final f in archive.files) {
      if (!f.isFile) continue;
      final norm = f.name.replaceAll('\\', '/');
      if (norm == 'pack.mcmeta') {
        final hasData = names.any((n) => n.startsWith('data/'));
        final hasAssets = names.any((n) => n.startsWith('assets/'));
        final kind = hasData && hasAssets
            ? 'Data + Resource Pack'
            : hasData
                ? 'Data Pack'
                : 'Resource Pack (Java)';
        final json = _safeDecodeJson(_readText(f));
        final pack = json?['pack'] as Map<String, dynamic>?;
        final format = pack?['pack_format'];
        return ParsedPackInfo(
          edition: MinecraftEdition.java,
          kind: kind,
          name: baseName,
          uuids: const [],
          version: format != null ? 'format $format' : null,
          entryCount: names.length,
        );
      }
    }

    return ParsedPackInfo(
      edition: fallbackEdition,
      kind: fallbackEdition == MinecraftEdition.java ? 'Arkib Java' : 'Arkib Bedrock',
      name: baseName,
      uuids: const [],
      entryCount: names.length,
    );
  }

  static MinecraftEdition _guessEditionByExt(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.jar')) return MinecraftEdition.java;
    if (lower.endsWith('.mcaddon') ||
        lower.endsWith('.mcpack') ||
        lower.endsWith('.mcworld')) {
      return MinecraftEdition.bedrock;
    }
    return MinecraftEdition.bedrock;
  }

  static String _readText(ArchiveFile file) {
    final data = file.content;
    return utf8.decode(data, allowMalformed: true);
  }

  static String _cleanPackName(String? raw, String fallback) {
    if (raw == null || raw.trim().isEmpty || raw.startsWith('pack.name')) {
      return fallback;
    }
    return raw.replaceAll(RegExp(r'§.'), '').trim();
  }

  static String? _tomlValue(String content, String key) {
    final re = RegExp(
      '^\\s*$key\\s*=\\s*["\']([^"\']+)["\']',
      multiLine: true,
    );
    return re.firstMatch(content)?.group(1)?.trim();
  }

  /// Strips JSONC comments (`//` and `/* ... */`) and trailing commas used in Bedrock packs.
  static Map<String, dynamic>? safeDecodeJsonc(String raw) => _safeDecodeJson(raw);

  static Map<String, dynamic>? _safeDecodeJson(String raw) {
    try {
      final cleaned = _stripJsonComments(raw);
      final decoded = jsonDecode(cleaned);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      // Ignore invalid JSON
    }
    return null;
  }

  static String _stripJsonComments(String input) {
    final out = StringBuffer();
    var inString = false;
    var escaped = false;
    var i = 0;

    while (i < input.length) {
      final ch = input[i];
      if (inString) {
        out.write(ch);
        if (escaped) {
          escaped = false;
        } else if (ch == '\\') {
          escaped = true;
        } else if (ch == '"') {
          inString = false;
        }
        i++;
        continue;
      }

      if (ch == '"') {
        inString = true;
        out.write(ch);
        i++;
        continue;
      }

      if (ch == '/' && i + 1 < input.length && input[i + 1] == '/') {
        i += 2;
        while (i < input.length && input[i] != '\n') {
          i++;
        }
        continue;
      }

      if (ch == '/' && i + 1 < input.length && input[i + 1] == '*') {
        i += 2;
        while (i + 1 < input.length &&
            !(input[i] == '*' && input[i + 1] == '/')) {
          i++;
        }
        i += 2;
        continue;
      }

      out.write(ch);
      i++;
    }

    // Remove trailing commas before } or ]
    return out.toString().replaceAllMapped(
          RegExp(r',\s*([}\]])'),
          (m) => m.group(1)!,
        );
  }
}
