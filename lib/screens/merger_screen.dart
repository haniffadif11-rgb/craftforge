import 'package:flutter/material.dart';

import '../models/addon_models.dart';
import '../models/app_models.dart';
import '../providers/app_state.dart';
import '../widgets/edition_badge.dart';
import '../widgets/ios_settings_widgets.dart';
import '../widgets/merge_chamber.dart';

/// MergerScreen matching `craftforge_try.html` verbatim:
/// - `Gabung` header + edition/CAMPUR badge
/// - Multi-stage `MergeChamberWidget`
/// - `PILIH ADDON (EDISI SAMA)` iOS grouped inset card with `✓` checkmarks
/// - Full-width `Mula Gabung Sekarang` + soft `Buka di Minecraft` when complete
class MergerScreen extends StatefulWidget {
  final AppState state;

  const MergerScreen({super.key, required this.state});

  @override
  State<MergerScreen> createState() => _MergerScreenState();
}

class _MergerScreenState extends State<MergerScreen> {
  final _nameCtrl = TextEditingController(text: 'Modra_Pack');

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final p = s.palette;
    final bottomPad = MediaQuery.of(context).padding.bottom + 106;
    final completed = s.completedDownloads;
    final selected = s.selectedMergeRecords;
    final edition = s.selectedMergeEdition;
    final conflict = s.hasEditionConflict;
    final report = s.lastMergeReport;

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.only(bottom: bottomPad),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Gabung',
                  style: TextStyle(
                    color: p.fg,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.65,
                  ),
                ),
                if (conflict)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x33F43F5E),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0x80F43F5E)),
                    ),
                    child: const Text(
                      'CAMPUR',
                      style: TextStyle(
                        color: Color(0xFFFDA4AF),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  )
                else
                  EditionBadge(
                    edition: edition ?? MinecraftEdition.bedrock,
                    palette: p,
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: MergeChamberWidget(
              packCount: selected.length,
              totalBytes: selected.fold<int>(0, (sum, r) => sum + r.totalBytes),
              edition: edition,
              isMerging: s.isMerging,
              isComplete: report != null && !s.isMerging,
              palette: p,
            ),
          ),
          if (s.mergeError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Text(
                s.mergeError!,
                style: TextStyle(
                  color: p.danger,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          IosSectionHeader(title: 'Pilih Addon (Edisi Sama)', palette: p),
          if (completed.isEmpty)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.line),
              ),
              child: Text(
                'Belum ada fail. Muat turun dari Teroka atau Import fail di tab Muat Turun.',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.fg2, fontSize: 12.6, height: 1.45),
              ),
            )
          else
            IosInsetGroup(
              palette: p,
              children: completed.map((rec) {
                final checked = s.selectedMergeIds.contains(rec.id);
                final tileColor = rec.edition == MinecraftEdition.java
                    ? const Color(0xFFD97706)
                    : const Color(0xFF15803D);
                return IosSettingRow(
                  palette: p,
                  leading: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: tileColor,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      rec.edition == MinecraftEdition.java
                          ? Icons.bolt_rounded
                          : Icons.layers_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  title: rec.name,
                  subtitle:
                      '${rec.edition.label} • ${rec.typeBadge.isNotEmpty ? rec.typeBadge : formatBytes(rec.totalBytes)}',
                  trailing: checked
                      ? Text(
                          '✓',
                          style: TextStyle(
                            color: p.accent,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        )
                      : null,
                  onTap: () => s.toggleMergeSelection(rec.id),
                );
              }).toList(),
            ),
          const SizedBox(height: 12),
          // Output name compact field + mode toggle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => s.setMergeMode(MergeMode.bundle),
                        child: Container(
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: s.mergeMode == MergeMode.bundle
                                ? p.accentSoft
                                : p.card,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: s.mergeMode == MergeMode.bundle
                                  ? p.accentBorder
                                  : p.line,
                            ),
                          ),
                          child: Text(
                            edition == MinecraftEdition.java
                                ? 'Modpack (.zip)'
                                : 'Bundle (.mcaddon)',
                            style: TextStyle(
                              color: s.mergeMode == MergeMode.bundle
                                  ? p.accent
                                  : p.fg2,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => s.setMergeMode(MergeMode.smart),
                        child: Container(
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: s.mergeMode == MergeMode.smart
                                ? p.accentSoft
                                : p.card,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: s.mergeMode == MergeMode.smart
                                  ? p.accentBorder
                                  : p.line,
                            ),
                          ),
                          child: Text(
                            edition == MinecraftEdition.java
                                ? 'Smart Pack Merge'
                                : 'Smart BP + RP',
                            style: TextStyle(
                              color: s.mergeMode == MergeMode.smart
                                  ? p.accent
                                  : p.fg2,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _nameCtrl,
                  style: TextStyle(color: p.fg, fontSize: 13.5),
                  decoration: InputDecoration(
                    hintText: 'Nama fail keluaran',
                    hintStyle: TextStyle(color: p.fg3),
                    filled: true,
                    fillColor: p.card,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: p.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: p.line),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 46,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: p.onAccent,
                      disabledBackgroundColor: p.card2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    onPressed: (s.isMerging || selected.length < 2 || conflict)
                        ? null
                        : () => s.runMerge(outputName: _nameCtrl.text),
                    child: Text(
                      s.isMerging
                          ? 'Sedang Menggabung...'
                          : conflict
                              ? 'Asingkan Edisi Dahulu'
                              : (report != null
                                  ? 'Ulang Gabung'
                                  : 'Mula Gabung Sekarang'),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                if (report != null && !s.isMerging) ...[
                  const SizedBox(height: 9),
                  SizedBox(
                    height: 42,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: p.accentSoft,
                        side: BorderSide(color: p.accentBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      onPressed: () async {
                        try {
                          if (report.edition == MinecraftEdition.java) {
                            await s.downloadService.shareOrOpenFile(
                              report.outputPath,
                              subject: report.outputName,
                            );
                          } else {
                            await s.downloadService.openInMinecraft(
                              report.outputPath,
                              fileName: report.outputName,
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('$e'),
                                action: report.edition == MinecraftEdition.bedrock
                                    ? SnackBarAction(
                                        label: 'Kongsi',
                                        onPressed: () =>
                                            s.downloadService.shareOrOpenFile(
                                          report.outputPath,
                                          subject: report.outputName,
                                        ),
                                      )
                                    : null,
                              ),
                            );
                          }
                        }
                      },
                      child: Text(
                        report.edition == MinecraftEdition.java
                            ? 'Kongsi ${report.outputName}'
                            : 'Buka di Minecraft',
                        style: TextStyle(
                          color: p.accent,
                          fontSize: 12.6,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
