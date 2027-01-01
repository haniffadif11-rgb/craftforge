import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/addon_models.dart';
import '../models/app_models.dart';
import '../providers/app_state.dart';
import '../widgets/edition_badge.dart';
import '../widgets/merge_chamber.dart';

class MergerScreen extends StatefulWidget {
  final AppState state;

  const MergerScreen({super.key, required this.state});

  @override
  State<MergerScreen> createState() => _MergerScreenState();
}

class _MergerScreenState extends State<MergerScreen> {
  final _nameCtrl = TextEditingController(text: 'CraftForge_Pack');

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final p = s.palette;
    final bottomPad = MediaQuery.of(context).padding.bottom + 108;
    final completed = s.completedDownloads;
    final selected = s.selectedMergeRecords;
    final edition = s.selectedMergeEdition;
    final conflict = s.hasEditionConflict;
    final report = s.lastMergeReport;

    final bundleLabel = edition == MinecraftEdition.java
        ? 'Modpack (.zip)'
        : 'Bundle (.mcaddon)';
    final smartLabel = edition == MinecraftEdition.java
        ? 'Smart Resource/Data'
        : 'Smart BP + RP';

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Gabung Pek',
                    style: TextStyle(
                      color: p.fg,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.9,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Cantum addon Bedrock atau mod/pek Java secara berasingan',
                    style: TextStyle(
                      color: p.fg2,
                      fontSize: 12.8,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MergeChamberWidget(
                packCount: selected.length,
                edition: edition,
                isMerging: s.isMerging,
                isComplete: report != null && !s.isMerging,
                palette: p,
              ),
            ),
          ),
          if (conflict)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: p.danger.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.danger.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: p.danger, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Edisi bercampur dikesan! Bedrock dan Java tidak boleh digabungkan bersama.',
                        style: TextStyle(
                          color: p.danger,
                          fontSize: 12.4,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (s.mergeError != null && !conflict)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: p.danger.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.danger.withValues(alpha: 0.35)),
                ),
                child: Text(
                  s.mergeError!,
                  style: TextStyle(
                    color: p.danger,
                    fontSize: 12.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          if (report != null && !s.isMerging)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.accentBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        EditionBadge(edition: report.edition, palette: p, compact: true),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            report.outputName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.fg,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${report.packCount} pek digabung  •  ${report.fileCount} fail  •  ${formatBytes(report.sizeBytes)}',
                      style: TextStyle(color: p.fg2, fontSize: 12.2),
                    ),
                    if (report.resolvedConflicts.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${report.resolvedConflicts.length} pertindihan fail diselesaikan.',
                        style: TextStyle(color: p.fg3, fontSize: 11.5),
                      ),
                    ],
                    if (report.warnings.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        report.warnings.first,
                        style: TextStyle(color: p.javaFg, fontSize: 11.5),
                      ),
                    ],
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 40,
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        onPressed: () => s.downloadService.shareOrOpenFile(
                          report.outputPath,
                          subject: report.outputName,
                        ),
                        icon: const Icon(Icons.ios_share_rounded, size: 17),
                        label: const Text(
                          'Buka / Kongsi Hasil',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          // Configuration block
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mod Gabungan',
                    style: TextStyle(
                      color: p.fg,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _ModeOption(
                        label: bundleLabel,
                        active: s.mergeMode == MergeMode.bundle,
                        palette: p,
                        onTap: () => s.setMergeMode(MergeMode.bundle),
                      ),
                      const SizedBox(width: 8),
                      _ModeOption(
                        label: smartLabel,
                        active: s.mergeMode == MergeMode.smart,
                        palette: p,
                        onTap: () => s.setMergeMode(MergeMode.smart),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Nama Fail Keluaran',
                    style: TextStyle(
                      color: p.fg,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameCtrl,
                    style: TextStyle(color: p.fg, fontSize: 14),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: p.card,
                      hintText: 'CraftForge_Pack',
                      hintStyle: TextStyle(color: p.fg3),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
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
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: p.onAccent,
                        disabledBackgroundColor: p.card2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: (s.isMerging || selected.length < 2 || conflict)
                          ? null
                          : () => s.runMerge(outputName: _nameCtrl.text),
                      icon: const Icon(Icons.layers_rounded, size: 19),
                      label: Text(
                        s.isMerging
                            ? 'Sedang Menggabung...'
                            : 'Gabung ${selected.length} Fail Sekarang',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Pilih Fail (${completed.length})',
                          style: TextStyle(
                            color: p.fg,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (selected.isNotEmpty)
                        GestureDetector(
                          onTap: s.clearMergeSelection,
                          child: Text(
                            'Kosongkan',
                            style: TextStyle(
                              color: p.fg2,
                              fontSize: 12.2,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (completed.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPad),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.line),
                  ),
                  child: Text(
                    'Belum ada fail siap dimuat turun. Muat turun dari Jelajah atau Import fail tempatan di tab Muat Turun.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: p.fg2,
                      fontSize: 13.2,
                      height: 1.45,
                    ),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPad),
              sliver: SliverList.builder(
                itemCount: completed.length,
                itemBuilder: (context, idx) {
                  final rec = completed[idx];
                  final checked = s.selectedMergeIds.contains(rec.id);
                  return GestureDetector(
                    onTap: () => s.toggleMergeSelection(rec.id),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: checked ? p.card2 : p.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: checked ? p.accent : p.line,
                          width: checked ? 1.3 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            checked
                                ? Icons.check_circle_rounded
                                : Icons.circle_outlined,
                            color: checked ? p.accent : p.fg3,
                            size: 22,
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    EditionBadge(
                                      edition: rec.edition,
                                      palette: p,
                                      compact: true,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        rec.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: p.fg,
                                          fontSize: 13.8,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${rec.fileName}  •  ${formatBytes(rec.totalBytes)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: p.fg3,
                                    fontSize: 11.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  final String label;
  final bool active;
  final CfPalette palette;
  final VoidCallback onTap;

  const _ModeOption({
    required this.label,
    required this.active,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? palette.accent : palette.card,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: active ? palette.accent : palette.line,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: active ? palette.onAccent : palette.fg2,
              fontSize: 12.2,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
