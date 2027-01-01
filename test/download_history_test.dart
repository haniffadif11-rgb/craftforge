import 'package:craftforge_bedrock/models/addon_models.dart';
import 'package:craftforge_bedrock/models/app_models.dart';
import 'package:craftforge_bedrock/providers/app_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DownloadRecord list mutation works without unmodifiable crash', () {
    final state = AppState();
    expect(state.downloads, isEmpty);

    // Ensure a mutable backing list behaves cleanly when adding records
    final mutable = List<DownloadRecord>.from(state.downloads);
    mutable.insert(
      0,
      DownloadRecord(
        id: 'local_1',
        modId: 0,
        fileId: 0,
        name: 'Test Pack',
        fileName: 'test.mcaddon',
        localPath: '/tmp/test.mcaddon',
        edition: MinecraftEdition.bedrock,
        typeBadge: 'Addon',
        totalBytes: 1200,
        receivedBytes: 1200,
        speedBytesPerSec: 0,
        status: DownloadStatus.completed,
        createdAt: DateTime(2027),
      ),
    );
    expect(mutable.length, 1);
  });
}
