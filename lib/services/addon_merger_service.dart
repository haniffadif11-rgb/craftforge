import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../models/addon_models.dart';
import '../models/app_models.dart';
import 'manifest_parser.dart';

class MergeException implements Exception {
  final String message;
  const MergeException(this.message);

  @override
  String toString() => message;
}

class _MergeInputFile {
  final String name;
  final Uint8List bytes;
  final MinecraftEdition edition;

  const _MergeInputFile({
    required this.name,
    required this.bytes,
    required this.edition,
  });
}

class _MergeRequest {
  final List<_MergeInputFile> inputs;
  final MinecraftEdition edition;
  final MergeMode mode;
  final ConflictResolution resolution;
  final String outputName;

  const _MergeRequest({
    required this.inputs,
    required this.edition,
    required this.mode,
    required this.resolution,
    required this.outputName,
  });
}

class _MergeOutput {
  final Uint8List bytes;
  final String outputName;
  final int fileCount;
  final List<String> resolvedConflicts;
  final List<String> warnings;
  final Map<String, String> generatedIds;

  const _MergeOutput({
    required this.bytes,
    required this.outputName,
    required this.fileCount,
    required this.resolvedConflicts,
    required this.warnings,
    required this.generatedIds,
  });
}

class AddonMergerService {
  AddonMergerService._();

  static const int _maxArchiveEntries = 10000;
  static const int _maxTotalUncompressedBytes = 250 * 1024 * 1024;

  static Future<MergeReport> mergeRecords({
    required List<DownloadRecord> records,
    required MergeMode mode,
    required ConflictResolution resolution,
    required String baseOutputName,
    required String outputDir,
  }) async {
    if (records.length < 2) {
      throw const MergeException(
        'Pilih sekurang-kurangnya 2 fail untuk digabungkan.',
      );
    }

    final editions = records.map((r) => r.edition).toSet();
    if (editions.length > 1) {
      throw const MergeException(
        'Addon Bedrock dan Mod Java tidak boleh digabungkan bersama. Sila pilih satu edisi sahaja.',
      );
    }
    final edition = editions.first;

    final inputs = <_MergeInputFile>[];
    for (final rec in records) {
      final f = File(rec.localPath);
      if (!await f.exists()) {
        throw MergeException('Fail "${rec.fileName}" tidak dijumpai di storan.');
      }
      inputs.add(
        _MergeInputFile(
          name: rec.fileName,
          bytes: await f.readAsBytes(),
          edition: rec.edition,
        ),
      );
    }

    final cleanName = _sanitizeBaseName(baseOutputName);
    final ext = edition == MinecraftEdition.bedrock ? '.mcaddon' : '.zip';
    final outputName = cleanName.endsWith(ext) ? cleanName : '$cleanName$ext';

    final request = _MergeRequest(
      inputs: inputs,
      edition: edition,
      mode: mode,
      resolution: resolution,
      outputName: outputName,
    );

    final result = await Isolate.run(() => _runMerge(request));

    final dir = Directory(outputDir);
    if (!await dir.exists()) await dir.create(recursive: true);
    final outPath = p.join(dir.path, result.outputName);
    await File(outPath).writeAsBytes(result.bytes, flush: true);

    return MergeReport(
      outputPath: outPath,
      outputName: result.outputName,
      edition: edition,
      mode: mode,
      packCount: records.length,
      fileCount: result.fileCount,
      sizeBytes: result.bytes.length,
      resolvedConflicts: result.resolvedConflicts,
      warnings: result.warnings,
      generatedIds: result.generatedIds,
    );
  }

  /// Pure in-memory merge entry point suitable for unit tests.
  static MergeReport mergeBytesForTest({
    required List<({String name, Uint8List bytes, MinecraftEdition edition})>
        inputs,
    required MergeMode mode,
    required ConflictResolution resolution,
    required String baseOutputName,
  }) {
    if (inputs.length < 2) {
      throw const MergeException('Minimum 2 fail diperlukan.');
    }
    final editions = inputs.map((i) => i.edition).toSet();
    if (editions.length > 1) {
      throw const MergeException(
        'Bedrock dan Java tidak boleh digabungkan bersama.',
      );
    }
    final edition = editions.first;
    final cleanName = _sanitizeBaseName(baseOutputName);
    final ext = edition == MinecraftEdition.bedrock ? '.mcaddon' : '.zip';
    final outputName = cleanName.endsWith(ext) ? cleanName : '$cleanName$ext';

    final result = _runMerge(
      _MergeRequest(
        inputs: inputs
            .map((i) =>
                _MergeInputFile(name: i.name, bytes: i.bytes, edition: i.edition))
            .toList(),
        edition: edition,
        mode: mode,
        resolution: resolution,
        outputName: outputName,
      ),
    );

    return MergeReport(
      outputPath: '',
      outputName: result.outputName,
      edition: edition,
      mode: mode,
      packCount: inputs.length,
      fileCount: result.fileCount,
      sizeBytes: result.bytes.length,
      resolvedConflicts: result.resolvedConflicts,
      warnings: result.warnings,
      generatedIds: result.generatedIds,
    );
  }

  static _MergeOutput _runMerge(_MergeRequest req) {
    if (req.edition == MinecraftEdition.bedrock) {
      return req.mode == MergeMode.bundle
          ? _mergeBedrockBundle(req)
          : _mergeBedrockSmart(req);
    }
    return req.mode == MergeMode.bundle
        ? _mergeJavaBundle(req)
        : _mergeJavaSmart(req);
  }

  static _MergeOutput _mergeBedrockBundle(_MergeRequest req) {
    final out = Archive();
    final conflicts = <String>[];
    final warnings = <String>[];
    final usedFolders = <String>{};
    var totalBytes = 0;

    for (final input in req.inputs) {
      Archive decoded;
      try {
        decoded = ZipDecoder().decodeBytes(input.bytes);
      } catch (_) {
        warnings.add('Fail "${input.name}" bukan arkib zip sah dan dilangkau.');
        continue;
      }

      var baseFolder = _sanitizeBaseName(p.basenameWithoutExtension(input.name));
      var folder = baseFolder;
      var suffix = 2;
      while (usedFolders.contains(folder.toLowerCase())) {
        folder = '${baseFolder}_$suffix';
        suffix++;
        conflicts.add('Nama folder bertindih diubah kepada "$folder".');
      }
      usedFolders.add(folder.toLowerCase());

      // Check if archive contains nested .mcpack files
      final nestedPacks = decoded.files
          .where((f) => f.isFile && f.name.toLowerCase().endsWith('.mcpack'))
          .toList();

      if (nestedPacks.isNotEmpty) {
        for (final np in nestedPacks) {
          final npName = p.basenameWithoutExtension(np.name);
          final targetFolder = _uniqueName(
            _sanitizeBaseName(npName),
            usedFolders,
          );
          try {
            final inner = ZipDecoder().decodeBytes(np.content);
            for (final f in inner.files) {
              if (!f.isFile) continue;
              final norm = _sanitizeArchivePath(f.name);
              if (norm == null) {
                warnings.add('Laluan tidak selamat dilangkau: ${f.name}');
                continue;
              }
              if (out.files.length >= _maxArchiveEntries) {
                throw const MergeException(
                  'Arkib terlalu besar (had maksimum $_maxArchiveEntries fail).',
                );
              }
              final bytes = Uint8List.fromList(f.content);
              totalBytes += bytes.length;
              if (totalBytes > _maxTotalUncompressedBytes) {
                throw const MergeException(
                  'Jumlah saiz kandungan melebihi had keselamatan (250 MB).',
                );
              }
              out.addFile(ArchiveFile('$targetFolder/$norm', bytes.length, bytes));
            }
          } catch (e) {
            if (e is MergeException) rethrow;
            final bytes = Uint8List.fromList(np.content);
            totalBytes += bytes.length;
            if (totalBytes > _maxTotalUncompressedBytes) {
              throw const MergeException(
                'Jumlah saiz kandungan melebihi had keselamatan (250 MB).',
              );
            }
            out.addFile(
              ArchiveFile('${folder}_${_sanitizeBaseName(p.basenameWithoutExtension(np.name))}.mcpack', bytes.length, bytes),
            );
          }
        }
      } else {
        for (final f in decoded.files) {
          if (!f.isFile) continue;
          final norm = _sanitizeArchivePath(f.name);
          if (norm == null) {
            warnings.add('Laluan tidak selamat dilangkau: ${f.name}');
            continue;
          }
          if (out.files.length >= _maxArchiveEntries) {
            throw const MergeException(
              'Arkib terlalu besar (had maksimum $_maxArchiveEntries fail).',
            );
          }
          final bytes = Uint8List.fromList(f.content);
          totalBytes += bytes.length;
          if (totalBytes > _maxTotalUncompressedBytes) {
            throw const MergeException(
              'Jumlah saiz kandungan melebihi had keselamatan (250 MB).',
            );
          }
          out.addFile(ArchiveFile('$folder/$norm', bytes.length, bytes));
        }
      }
    }

    final encoded = Uint8List.fromList(ZipEncoder().encode(out));
    return _MergeOutput(
      bytes: encoded,
      outputName: req.outputName,
      fileCount: out.files.length,
      resolvedConflicts: conflicts,
      warnings: warnings,
      generatedIds: const {},
    );
  }

  static _MergeOutput _mergeBedrockSmart(_MergeRequest req) {
    final bpFiles = <String, Uint8List>{};
    final rpFiles = <String, Uint8List>{};
    final conflicts = <String>[];
    final warnings = <String>[];
    final bpLang = <String, Map<String, String>>{};
    final rpLang = <String, Map<String, String>>{};
    var totalBytes = 0;

    void collectPack(Archive archive, String sourceLabel) {
      final isNested = archive.files.any(
        (f) => f.isFile && f.name.toLowerCase().endsWith('.mcpack'),
      );
      if (isNested) {
        for (final f in archive.files) {
          if (!f.isFile) continue;
          if (f.name.toLowerCase().endsWith('.mcpack')) {
            try {
              final inner = ZipDecoder().decodeBytes(f.content);
              collectPack(inner, '$sourceLabel/${p.basename(f.name)}');
            } catch (_) {
              warnings.add('Gagal membuka pek "${f.name}" dalam $sourceLabel.');
            }
          }
        }
        return;
      }

      // Group files by manifest.json directory root
      final manifestDirs = <String, Map<String, dynamic>>{};
      for (final f in archive.files) {
        if (!f.isFile) continue;
        final norm = f.name.replaceAll('\\', '/');
        if (norm.toLowerCase() == 'manifest.json' ||
            norm.toLowerCase().endsWith('/manifest.json')) {
          final dir = norm.contains('/')
              ? norm.substring(0, norm.lastIndexOf('/') + 1)
              : '';
          final json = ManifestParser.safeDecodeJsonc(
            utf8.decode(f.content, allowMalformed: true),
          );
          if (json != null) {
            manifestDirs[dir] = json;
          }
        }
      }

      if (manifestDirs.isEmpty) {
        warnings.add('Tiada manifest.json ditemui dalam "$sourceLabel".');
        return;
      }

      for (final entry in manifestDirs.entries) {
        final rootPrefix = entry.key;
        final manifest = entry.value;
        final modules = manifest['modules'] as List<dynamic>? ?? const [];
        var isBp = false;
        var isRp = false;
        for (final m in modules) {
          if (m is Map<String, dynamic>) {
            final t = (m['type'] as String? ?? '').toLowerCase();
            if (t == 'data' || t == 'script') isBp = true;
            if (t == 'resources') isRp = true;
          }
        }
        final targetMap = isBp ? bpFiles : (isRp ? rpFiles : bpFiles);
        final langMap = isBp ? bpLang : rpLang;
        final targetLabel = isBp ? 'BP' : 'RP';

        for (final f in archive.files) {
          if (!f.isFile) continue;
          final norm = _sanitizeArchivePath(f.name);
          if (norm == null) {
            warnings.add('Laluan tidak selamat dilangkau: ${f.name}');
            continue;
          }
          if (!norm.startsWith(rootPrefix)) continue;
          final rel = norm.substring(rootPrefix.length);
          if (rel.isEmpty || rel.toLowerCase() == 'manifest.json') continue;
          if (bpFiles.length + rpFiles.length >= _maxArchiveEntries) {
            throw const MergeException(
              'Arkib terlalu besar (had maksimum $_maxArchiveEntries fail).',
            );
          }

          final content = Uint8List.fromList(f.content);
          totalBytes += content.length;
          if (totalBytes > _maxTotalUncompressedBytes) {
            throw const MergeException(
              'Jumlah saiz kandungan melebihi had keselamatan (250 MB).',
            );
          }
          if (rel.toLowerCase().endsWith('.lang')) {
            final map = langMap.putIfAbsent(rel, () => <String, String>{});
            final lines = utf8.decode(content, allowMalformed: true).split('\n');
            for (final line in lines) {
              final trimmed = line.trim();
              if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
              final eq = trimmed.indexOf('=');
              if (eq > 0) {
                final k = trimmed.substring(0, eq).trim();
                final v = trimmed.substring(eq + 1);
                if (map.containsKey(k)) {
                  if (req.resolution == ConflictResolution.keepLast) {
                    map[k] = v;
                  }
                } else {
                  map[k] = v;
                }
              }
            }
            continue;
          }

          if (targetMap.containsKey(rel)) {
            if (rel.toLowerCase().endsWith('.json')) {
              final existingJson = ManifestParser.safeDecodeJsonc(
                utf8.decode(targetMap[rel]!, allowMalformed: true),
              );
              final incomingJson = ManifestParser.safeDecodeJsonc(
                utf8.decode(content, allowMalformed: true),
              );
              if (existingJson != null && incomingJson != null) {
                final merged = _deepMergeMap(
                  existingJson,
                  incomingJson,
                  req.resolution,
                );
                targetMap[rel] = Uint8List.fromList(
                  utf8.encode(const JsonEncoder.withIndent('  ').convert(merged)),
                );
                conflicts.add('[$targetLabel] JSON digabung: $rel');
                continue;
              }
            }
            if (req.resolution == ConflictResolution.keepLast) {
              targetMap[rel] = content;
              conflicts.add('[$targetLabel] Diganti (terkini): $rel');
            } else if (req.resolution == ConflictResolution.keepFirst) {
              conflicts.add('[$targetLabel] Dikekalkan (pertama): $rel');
            } else {
              conflicts.add('[$targetLabel] Dilangkau: $rel');
            }
          } else {
            targetMap[rel] = content;
          }
        }
      }
    }

    for (final input in req.inputs) {
      try {
        final decoded = ZipDecoder().decodeBytes(input.bytes);
        collectPack(decoded, input.name);
      } catch (_) {
        warnings.add('Fail "${input.name}" rosak dan dilangkau.');
      }
    }

    const uuidGen = Uuid();
    final generatedIds = <String, String>{};
    final out = Archive();

    String? bpHeaderId;
    String? rpHeaderId;
    if (bpFiles.isNotEmpty || bpLang.isNotEmpty) {
      bpHeaderId = uuidGen.v4();
      generatedIds['bp_header'] = bpHeaderId;
    }
    if (rpFiles.isNotEmpty || rpLang.isNotEmpty) {
      rpHeaderId = uuidGen.v4();
      generatedIds['rp_header'] = rpHeaderId;
    }

    final displayBase = p.basenameWithoutExtension(req.outputName);

    if (bpHeaderId != null) {
      final bpModuleId = uuidGen.v4();
      generatedIds['bp_module'] = bpModuleId;
      final manifest = <String, dynamic>{
        'format_version': 2,
        'header': {
          'name': '$displayBase (BP)',
          'description': 'Digabungkan menggunakan Modra Smart Merge',
          'uuid': bpHeaderId,
          'version': [1, 0, 0],
          'min_engine_version': [1, 21, 0],
        },
        'modules': [
          {
            'type': 'data',
            'uuid': bpModuleId,
            'version': [1, 0, 0],
          },
        ],
        if (rpHeaderId != null)
          'dependencies': [
            {
              'uuid': rpHeaderId,
              'version': [1, 0, 0],
            },
          ],
      };
      final mBytes = Uint8List.fromList(
        utf8.encode(const JsonEncoder.withIndent('  ').convert(manifest)),
      );
      out.addFile(ArchiveFile('BP/manifest.json', mBytes.length, mBytes));

      for (final e in bpFiles.entries) {
        out.addFile(ArchiveFile('BP/${e.key}', e.value.length, e.value));
      }
      for (final l in bpLang.entries) {
        final content = l.value.entries.map((e) => '${e.key}=${e.value}').join('\n');
        final b = Uint8List.fromList(utf8.encode(content));
        out.addFile(ArchiveFile('BP/${l.key}', b.length, b));
      }
    }

    if (rpHeaderId != null) {
      final rpModuleId = uuidGen.v4();
      generatedIds['rp_module'] = rpModuleId;
      final manifest = <String, dynamic>{
        'format_version': 2,
        'header': {
          'name': '$displayBase (RP)',
          'description': 'Digabungkan menggunakan Modra Smart Merge',
          'uuid': rpHeaderId,
          'version': [1, 0, 0],
          'min_engine_version': [1, 21, 0],
        },
        'modules': [
          {
            'type': 'resources',
            'uuid': rpModuleId,
            'version': [1, 0, 0],
          },
        ],
      };
      final mBytes = Uint8List.fromList(
        utf8.encode(const JsonEncoder.withIndent('  ').convert(manifest)),
      );
      out.addFile(ArchiveFile('RP/manifest.json', mBytes.length, mBytes));

      for (final e in rpFiles.entries) {
        out.addFile(ArchiveFile('RP/${e.key}', e.value.length, e.value));
      }
      for (final l in rpLang.entries) {
        final content = l.value.entries.map((e) => '${e.key}=${e.value}').join('\n');
        final b = Uint8List.fromList(utf8.encode(content));
        out.addFile(ArchiveFile('RP/${l.key}', b.length, b));
      }
    }

    if (out.files.isEmpty) {
      throw const MergeException(
        'Tiada kandungan Bedrock BP/RP sah ditemui untuk Smart Merge. Cuba mod Bundle (.mcaddon).',
      );
    }

    final encoded = Uint8List.fromList(ZipEncoder().encode(out));
    return _MergeOutput(
      bytes: encoded,
      outputName: req.outputName,
      fileCount: out.files.length,
      resolvedConflicts: conflicts,
      warnings: warnings,
      generatedIds: generatedIds,
    );
  }

  static _MergeOutput _mergeJavaBundle(_MergeRequest req) {
    final out = Archive();
    final manifestEntries = <Map<String, dynamic>>[];
    final warnings = <String>[];

    for (final input in req.inputs) {
      final info = ManifestParser.inspectBytes(input.bytes, input.name);
      final lower = input.name.toLowerCase();
      String folder = 'mods';
      if (lower.endsWith('.zip')) {
        if (info.kind.contains('Data Pack')) {
          folder = 'datapacks';
        } else {
          folder = 'resourcepacks';
        }
      }
      final safe = p.basename(input.name);
      out.addFile(ArchiveFile('$folder/$safe', input.bytes.length, input.bytes));
      manifestEntries.add({
        'file': '$folder/$safe',
        'name': info.name,
        'kind': info.kind,
        'version': info.version,
      });
    }

    final manifestBytes = Uint8List.fromList(
      utf8.encode(
        const JsonEncoder.withIndent('  ').convert({
          'format': 'craftforge-java-modpack',
          'edition': 'java',
          'createdAt': DateTime.now().toUtc().toIso8601String(),
          'entries': manifestEntries,
        }),
      ),
    );
    out.addFile(
      ArchiveFile(
        'craftforge_manifest.json',
        manifestBytes.length,
        manifestBytes,
      ),
    );

    final encoded = Uint8List.fromList(ZipEncoder().encode(out));
    return _MergeOutput(
      bytes: encoded,
      outputName: req.outputName,
      fileCount: out.files.length,
      resolvedConflicts: const [],
      warnings: warnings,
      generatedIds: const {},
    );
  }

  static _MergeOutput _mergeJavaSmart(_MergeRequest req) {
    final mergedFiles = <String, Uint8List>{};
    final conflicts = <String>[];
    final warnings = <String>[];
    var packFormat = 34;
    var totalBytes = 0;

    for (final input in req.inputs) {
      if (input.name.toLowerCase().endsWith('.jar')) {
        final safe = _sanitizeBaseName(p.basenameWithoutExtension(input.name)) + '.jar';
        totalBytes += input.bytes.length;
        if (totalBytes > _maxTotalUncompressedBytes) {
          throw const MergeException(
            'Jumlah saiz kandungan melebihi had keselamatan (250 MB).',
          );
        }
        mergedFiles['mods/$safe'] = input.bytes;
        warnings.add(
          'Mod bytecode "$safe" tidak diubah; dimasukkan ke folder mods/.',
        );
        continue;
      }

      Archive decoded;
      try {
        decoded = ZipDecoder().decodeBytes(input.bytes);
      } catch (_) {
        warnings.add('Fail "${input.name}" bukan arkib zip sah dan dilangkau.');
        continue;
      }

      for (final f in decoded.files) {
        if (!f.isFile) continue;
        final norm = _sanitizeArchivePath(f.name);
        if (norm == null) {
          warnings.add('Laluan tidak selamat dilangkau: ${f.name}');
          continue;
        }
        if (norm == 'pack.mcmeta') {
          final json = ManifestParser.safeDecodeJsonc(
            utf8.decode(f.content, allowMalformed: true),
          );
          final pf = (json?['pack'] as Map<String, dynamic>?)?['pack_format'];
          if (pf is int && pf > packFormat) packFormat = pf;
          continue;
        }
        if (mergedFiles.length >= _maxArchiveEntries) {
          throw const MergeException(
            'Arkib terlalu besar (had maksimum $_maxArchiveEntries fail).',
          );
        }
        final bytes = Uint8List.fromList(f.content);
        totalBytes += bytes.length;
        if (totalBytes > _maxTotalUncompressedBytes) {
          throw const MergeException(
            'Jumlah saiz kandungan melebihi had keselamatan (250 MB).',
          );
        }
        if (mergedFiles.containsKey(norm)) {
          if (norm.toLowerCase().endsWith('.json')) {
            final a = ManifestParser.safeDecodeJsonc(
              utf8.decode(mergedFiles[norm]!, allowMalformed: true),
            );
            final b = ManifestParser.safeDecodeJsonc(
              utf8.decode(bytes, allowMalformed: true),
            );
            if (a != null && b != null) {
              mergedFiles[norm] = Uint8List.fromList(
                utf8.encode(
                  const JsonEncoder.withIndent('  ')
                      .convert(_deepMergeMap(a, b, req.resolution)),
                ),
              );
              conflicts.add('JSON digabung: $norm');
              continue;
            }
          }
          if (req.resolution == ConflictResolution.keepLast) {
            mergedFiles[norm] = bytes;
            conflicts.add('Diganti (terkini): $norm');
          } else {
            conflicts.add('Dikekalkan (pertama): $norm');
          }
        } else {
          mergedFiles[norm] = bytes;
        }
      }
    }

    final mcmetaBytes = Uint8List.fromList(
      utf8.encode(
        const JsonEncoder.withIndent('  ').convert({
          'pack': {
            'pack_format': packFormat,
            'description': 'Digabungkan oleh Modra',
          },
        }),
      ),
    );
    final out = Archive();
    out.addFile(ArchiveFile('pack.mcmeta', mcmetaBytes.length, mcmetaBytes));
    for (final e in mergedFiles.entries) {
      out.addFile(ArchiveFile(e.key, e.value.length, e.value));
    }

    final encoded = Uint8List.fromList(ZipEncoder().encode(out));
    return _MergeOutput(
      bytes: encoded,
      outputName: req.outputName,
      fileCount: out.files.length,
      resolvedConflicts: conflicts,
      warnings: warnings,
      generatedIds: const {},
    );
  }

  static Map<String, dynamic> _deepMergeMap(
    Map<String, dynamic> base,
    Map<String, dynamic> incoming,
    ConflictResolution resolution,
  ) {
    final result = Map<String, dynamic>.from(base);
    for (final entry in incoming.entries) {
      final existing = result[entry.key];
      final next = entry.value;
      if (existing is Map<String, dynamic> && next is Map<String, dynamic>) {
        result[entry.key] = _deepMergeMap(existing, next, resolution);
      } else if (!result.containsKey(entry.key) ||
          resolution == ConflictResolution.keepLast) {
        result[entry.key] = next;
      }
    }
    return result;
  }

  static String _uniqueName(String base, Set<String> used) {
    var candidate = base;
    var i = 2;
    while (used.contains(candidate.toLowerCase())) {
      candidate = '${base}_$i';
      i++;
    }
    used.add(candidate.toLowerCase());
    return candidate;
  }

  static String _sanitizeBaseName(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
    return cleaned.isEmpty ? 'Modra_Merged' : cleaned;
  }

  /// Normalizes a zip entry path and rejects Zip-Slip traversal attempts
  /// (`..`, leading `/`, Windows drive letters, or null bytes).
  static String? _sanitizeArchivePath(String raw) {
    if (raw.contains('\u0000')) return null;
    final normalized = raw.replaceAll('\\', '/').trim();
    if (normalized.isEmpty || normalized.startsWith('/')) return null;
    if (RegExp(r'^[a-zA-Z]:').hasMatch(normalized)) return null;

    final segments = <String>[];
    for (final seg in normalized.split('/')) {
      if (seg.isEmpty || seg == '.') continue;
      if (seg == '..') return null;
      segments.add(seg);
    }
    if (segments.isEmpty) return null;
    return segments.join('/');
  }
}
