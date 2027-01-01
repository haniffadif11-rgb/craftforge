import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/addon_models.dart';
import '../models/app_models.dart';
import '../providers/app_state.dart';
import '../widgets/edition_badge.dart';

class DownloadsScreen extends StatefulWidget {
  final AppState state;

  const DownloadsScreen({super.key, required this.state});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  bool _showActiveOnly = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final p = s.palette;
    final bottomPad = MediaQuery.of(context).padding.bottom + 104;

    final items = s.downloads.where((d) {
      if (_showActiveOnly) return d.status == DownloadStatus.downloading;
      return d.status != DownloadStatus.downloading;
    }).toList();

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Muat Turun',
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
                          '${s.completedDownloads.length} fail  •  ${formatBytes(s.storageBytes)}',
                          style: TextStyle(
                            color: p.fg2,
                            fontSize: 12.8,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () async {
                      try {
                        final imported = await s.importLocalFile();
                        if (imported != null && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Diimport: ${imported.fileName} (${imported.edition.label})',
                              ),
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Import gagal: $e')),
                          );
                        }
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: p.accent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            color: p.onAccent,
                            size: 17,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Import',
                            style: TextStyle(
                              color: p.onAccent,
                              fontSize: 12.8,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Segmented filter: Selesai / Aktif
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              padding: const EdgeInsets.all(4),
              height: 40,
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.line),
              ),
              child: Row(
                children: [
                  _TabPill(
                    label: 'Selesai (${s.downloads.length - s.activeDownloadsCount})',
                    active: !_showActiveOnly,
                    palette: p,
                    onTap: () => setState(() => _showActiveOnly = false),
                  ),
                  _TabPill(
                    label: 'Aktif (${s.activeDownloadsCount})',
                    active: _showActiveOnly,
                    palette: p,
                    onTap: () => setState(() => _showActiveOnly = true),
                  ),
                ],
              ),
            ),
          ),
          if (items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(28, 12, 28, bottomPad),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _showActiveOnly
                          ? Icons.downloading_rounded
                          : Icons.folder_open_rounded,
                      color: p.fg3,
                      size: 46,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _showActiveOnly
                          ? 'Tiada muat turun yang sedang aktif.'
                          : 'Belum ada fail. Muat turun dari Jelajah atau tekan Import untuk tambah fail tempatan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: p.fg2,
                        fontSize: 13.8,
                        height: 1.45,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPad),
              sliver: SliverList.builder(
                itemCount: items.length,
                itemBuilder: (context, idx) {
                  final rec = items[idx];
                  return _DownloadRowCard(
                    record: rec,
                    state: s,
                    palette: p,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool active;
  final CfPalette palette;
  final VoidCallback onTap;

  const _TabPill({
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
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? palette.card2 : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? palette.fg : palette.fg2,
              fontSize: 12.6,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _DownloadRowCard extends StatelessWidget {
  final DownloadRecord record;
  final AppState state;
  final CfPalette palette;

  const _DownloadRowCard({
    required this.record,
    required this.state,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final selected = state.selectedMergeIds.contains(record.id);
    final isDownloading = record.status == DownloadStatus.downloading;
    final isDone = record.status == DownloadStatus.completed;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? p.accent : p.line,
          width: selected ? 1.2 : 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: p.card2,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.line),
                ),
                clipBehavior: Clip.antiAlias,
                child: (record.logoUrl != null && record.logoUrl!.isNotEmpty)
                    ? CachedNetworkImage(
                        imageUrl: record.logoUrl!,
                        fit: BoxFit.cover,
                      )
                    : Icon(
                        Icons.inventory_2_outlined,
                        color: p.fg3,
                        size: 22,
                      ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        EditionBadge(
                          edition: record.edition,
                          palette: p,
                          compact: true,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            record.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.fg,
                              fontSize: 14.3,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      record.packSummary ?? record.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.fg2, fontSize: 11.8),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isDone
                          ? formatBytes(record.totalBytes)
                          : isDownloading
                              ? '${(record.progress * 100).round()}%  •  ${formatBytes(record.receivedBytes)} / ${formatBytes(record.totalBytes)}'
                              : (record.errorMessage ?? 'Terhenti'),
                      style: TextStyle(
                        color: record.status == DownloadStatus.failed
                            ? p.danger
                            : p.fg3,
                        fontSize: 11.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (isDownloading)
                IconButton(
                  onPressed: () => state.cancelDownload(record.id),
                  icon: Icon(Icons.close_rounded, color: p.danger, size: 20),
                )
              else
                IconButton(
                  onPressed: () => state.deleteDownload(record),
                  icon: Icon(Icons.delete_outline_rounded, color: p.fg3, size: 20),
                ),
            ],
          ),
          if (isDownloading) ...[
            const SizedBox(height: 9),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: record.totalBytes > 0 ? record.progress : null,
                minHeight: 5,
                backgroundColor: p.card2,
                valueColor: AlwaysStoppedAnimation<Color>(p.accent),
              ),
            ),
          ],
          if (isDone) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 36,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.lineStrong),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () async {
                        try {
                          await state.shareDownload(record);
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Gagal: $e')),
                            );
                          }
                        }
                      },
                      icon: Icon(
                        Icons.ios_share_rounded,
                        size: 15,
                        color: p.fg,
                      ),
                      label: Text(
                        'Buka / Kongsi',
                        style: TextStyle(
                          color: p.fg,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SizedBox(
                    height: 36,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: selected ? p.card2 : p.accent,
                        foregroundColor: selected ? p.fg : p.onAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => state.toggleMergeSelection(record.id),
                      icon: Icon(
                        selected ? Icons.check_rounded : Icons.layers_rounded,
                        size: 15,
                      ),
                      label: Text(
                        selected ? 'Dipilih' : '+ Gabung',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
