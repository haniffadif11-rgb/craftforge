import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:craftforge_bedrock/models/addon_models.dart';
import 'package:craftforge_bedrock/services/manifest_parser.dart';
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
  group('ManifestParser', () {
    test('detects Bedrock Behavior Pack with JSONC comments', () {
      final bytes = _zipOf({
        'manifest.json': '''
        {
          // Bedrock comment test
          "format_version": 2,
          "header": {
            "name": "§aHero Addon",
            "uuid": "11111111-1111-1111-1111-111111111111",
            "version": [1, 2, 0],
          },
          "modules": [
            { "type": "data", "uuid": "22222222-2222-2222-2222-222222222222", "version": [1, 2, 0] }
          ]
        }
        ''',
      });

      final info = ManifestParser.inspectBytes(bytes, 'hero.mcpack');
      expect(info.edition, MinecraftEdition.bedrock);
      expect(info.hasBehavior, isTrue);
      expect(info.name, 'Hero Addon');
      expect(info.version, '1.2.0');
      expect(info.uuids, hasLength(2));
    });

    test('detects Java Fabric mod', () {
      final bytes = _zipOf({
        'fabric.mod.json': jsonEncode({
          'id': 'sodium',
          'name': 'Sodium',
          'version': '0.6.0',
        }),
      });

      final info = ManifestParser.inspectBytes(bytes, 'sodium.jar');
      expect(info.edition, MinecraftEdition.java);
      expect(info.kind, 'Fabric Mod');
      expect(info.name, 'Sodium');
      expect(info.version, '0.6.0');
    });

    test('detects Java Resource Pack via pack.mcmeta', () {
      final bytes = _zipOf({
        'pack.mcmeta': jsonEncode({
          'pack': {'pack_format': 34, 'description': 'Test'},
        }),
        'assets/minecraft/textures/block/stone.png': 'png',
      });

      final info = ManifestParser.inspectBytes(bytes, 'faithful.zip');
      expect(info.edition, MinecraftEdition.java);
      expect(info.kind, 'Resource Pack (Java)');
    });
  });
}
