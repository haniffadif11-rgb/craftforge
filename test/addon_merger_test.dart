import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:craftforge_bedrock/models/addon_models.dart';
import 'package:craftforge_bedrock/models/app_models.dart';
import 'package:craftforge_bedrock/services/addon_merger_service.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _zipOf(Map<String, String> files) {
  final archive = Archive();
  for (final e in files.entries) {
    final b = utf8.encode(e.value);
    archive.addFile(ArchiveFile(e.key, b.length, b));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

void main() {
  group('AddonMergerService', () {
    test('blocks mixing Bedrock and Java editions', () {
      final br = _zipOf({'manifest.json': '{"header":{"name":"A"},"modules":[{"type":"data"}]}'});
      final jv = _zipOf({'fabric.mod.json': '{"id":"b","name":"B"}'});

      expect(
        () => AddonMergerService.mergeBytesForTest(
          inputs: [
            (name: 'a.mcpack', bytes: br, edition: MinecraftEdition.bedrock),
            (name: 'b.jar', bytes: jv, edition: MinecraftEdition.java),
          ],
          mode: MergeMode.bundle,
          resolution: ConflictResolution.keepLast,
          baseOutputName: 'mixed',
        ),
        throwsA(isA<MergeException>()),
      );
    });

    test('smart merges Bedrock BP + RP and generates fresh linked UUIDs', () {
      final bp1 = _zipOf({
        'manifest.json': jsonEncode({
          'format_version': 2,
          'header': {'name': 'Pack 1', 'uuid': 'old-1', 'version': [1, 0, 0]},
          'modules': [{'type': 'data', 'uuid': 'mod-1', 'version': [1, 0, 0]}],
        }),
        'items/sword.json': jsonEncode({'format_version': '1.21.0', 'a': 1}),
      });
      final rp2 = _zipOf({
        'manifest.json': jsonEncode({
          'format_version': 2,
          'header': {'name': 'Pack 2', 'uuid': 'old-2', 'version': [1, 0, 0]},
          'modules': [{'type': 'resources', 'uuid': 'mod-2', 'version': [1, 0, 0]}],
        }),
        'texts/en_US.lang': 'item.sword=Pedang Kuat',
      });

      final report = AddonMergerService.mergeBytesForTest(
        inputs: [
          (name: 'bp1.mcpack', bytes: bp1, edition: MinecraftEdition.bedrock),
          (name: 'rp2.mcpack', bytes: rp2, edition: MinecraftEdition.bedrock),
        ],
        mode: MergeMode.smart,
        resolution: ConflictResolution.keepLast,
        baseOutputName: 'MegaPack',
      );

      expect(report.outputName, 'MegaPack.mcaddon');
      expect(report.edition, MinecraftEdition.bedrock);
      expect(report.generatedIds['bp_header'], isNotNull);
      expect(report.generatedIds['rp_header'], isNotNull);
      expect(report.fileCount, greaterThanOrEqualTo(4));
    });

    test('bundles Java mods into a zip modpack', () {
      final m1 = _zipOf({'fabric.mod.json': '{"id":"m1","name":"Mod 1"}'});
      final m2 = _zipOf({'fabric.mod.json': '{"id":"m2","name":"Mod 2"}'});

      final report = AddonMergerService.mergeBytesForTest(
        inputs: [
          (name: 'mod1.jar', bytes: m1, edition: MinecraftEdition.java),
          (name: 'mod2.jar', bytes: m2, edition: MinecraftEdition.java),
        ],
        mode: MergeMode.bundle,
        resolution: ConflictResolution.keepLast,
        baseOutputName: 'MyModpack',
      );

      expect(report.outputName, 'MyModpack.zip');
      expect(report.edition, MinecraftEdition.java);
      expect(report.fileCount, 3); // 2 mods + craftforge_manifest.json
    });

    test('blocks Zip-Slip traversal paths during Bedrock bundle merge', () {
      final evil = _zipOf({
        'manifest.json': '{"header":{"name":"Safe"},"modules":[{"type":"data"}]}',
        '../../evil.txt': 'pwned',
        '/absolute/secret.txt': 'nope',
        'items/good.json': '{"ok":true}',
      });
      final clean = _zipOf({
        'manifest.json': '{"header":{"name":"Clean"},"modules":[{"type":"data"}]}',
      });

      final report = AddonMergerService.mergeBytesForTest(
        inputs: [
          (name: 'evil.mcpack', bytes: evil, edition: MinecraftEdition.bedrock),
          (name: 'clean.mcpack', bytes: clean, edition: MinecraftEdition.bedrock),
        ],
        mode: MergeMode.bundle,
        resolution: ConflictResolution.keepLast,
        baseOutputName: 'SafePack',
      );

      expect(report.warnings.length, greaterThanOrEqualTo(2));
      expect(report.fileCount, 3); // manifest + items/good.json + clean manifest
    });
  });
}
