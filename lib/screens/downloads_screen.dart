import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/addon_models.dart';
import '../models/app_models.dart';
import '../providers/app_state.dart';
import '../widgets/ios_settings_widgets.dart';

/// DownloadsScreen matching `craftforge_try.html` verbatim:
/// - `Muat Turun` + soft-accent `Import` pill
/// - `Selesai | Aktif` `.seg-2` control
/// - Clean iOS grouped inset card list (tap row for Buka/Kongsi, +Gabung, Padam)
class DownloadsScreen extends StatefulWidget {
  final AppState state;

  const DownloadsScreen({super.key, required this.state});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  bool _showActiveOnly = false;

  void _openRecordSheet(BuildContext context, DownloadRecord rec) {
    final s = widget.state;
    final p = s.palette;
    final inMerger = s.selectedMergeIds.contains(rec.id);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.lineStrong,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                rec.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.fg,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${rec.edition.label} • ${formatBytes(rec.totalBytes)} • ${rec.fileName}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.fg3, fontSize: 12),
              ),
              const SizedBox(height: 16),
              if (rec.status == DownloadStatus.completed) ...[
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    try {
                      await s.openInMinecraft(rec);
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('$e'),
                            action: rec.edition == MinecraftEdition.bedrock
                                ? SnackBarAction(
                                    label: 'Kongsi',
                                    onPressed: () => s.shareDownload(rec),
                                  )
                                : null,
                          ),
                        );
                      }
                    }
                  },
                  icon: Icon(
                    rec.edition == MinecraftEdition.java
                        ? Icons.ios_share_rounded
                        : Icons.open_in_new_rounded,
                    size: 18,
                  ),
                  label: Text(
                    rec.edition == MinecraftEdition.java
                        ? 'Kongsi .jar / .zip'
                        : 'Buka di Minecraft',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (rec.edition == MinecraftEdition.bedrock) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.lineStrong),
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      try {
                        await s.shareDownload(rec);
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Gagal berkongsi fail: $e')),
                          );
                        }
                      }
                    },
                    icon: Icon(
                      Icons.ios_share_rounded,
                      size: 17,
                      color: p.fg,
                    ),
                    label: Text(
                      'Kongsi Fail',
                      style: TextStyle(
                        color: p.fg,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: p.lineStrong),
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  onPressed: () {
                    s.toggleMergeSelection(rec.id);
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          inMerger
                              ? 'Dikeluarkan daripada Gabung.'
                              : 'Ditambah ke senarai Gabung.',
                        ),
                      ),
                    );
                  },
                  icon: Icon(
                    inMerger ? Icons.check_rounded : Icons.layers_rounded,
                    size: 18,
                    color: p.fg,
                  ),
                  label: Text(
                    inMerger ? 'Dalam Senarai Gabung' : '+ Tambah ke Gabung',
                    style: TextStyle(color: p.fg, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              TextButton.icon(
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  if (rec.status == DownloadStatus.downloading) {
                    s.cancelDownload(rec.id);
                  } else {
                    await s.deleteDownload(rec);
                  }
                },
                icon: Icon(Icons.delete_outline_rounded, color: p.danger, size: 18),
                label: Text(
                  rec.status == DownloadStatus.downloading
                      ? 'Batal Muat Turun'
                      : 'Padam Fail',
                  style: TextStyle(color: p.danger, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Muat Turun',
                    style: TextStyle(
                      color: p.fg,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.65,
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
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: p.accentSoft,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: p.accentBorder),
                      ),
                      child: Text(
                        'Import',
                        style: TextStyle(
                          color: p.accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Exact HTML `.seg-2` control
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              padding: const EdgeInsets.all(3),
              height: 36,
              decoration: BoxDecoration(
                color: p.card2,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                children: [
                  _Seg2Tab(
                    label: 'Selesai',
                    active: !_showActiveOnly,
                    palette: p,
                    onTap: () => setState(() => _showActiveOnly = false),
                  ),
                  _Seg2Tab(
                    label: 'Aktif',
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
                      size: 42,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _showActiveOnly
                          ? 'Tiada muat turun yang sedang aktif.'
                          : 'Belum ada fail. Muat turun dari Teroka atau tekan Import.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: p.fg2,
                        fontSize: 13.2,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomPad),
                child: IosInsetGroup(
                  palette: p,
                  children: items.map((rec) {
                    final isDl = rec.status == DownloadStatus.downloading;
                    final tileColor = rec.edition == MinecraftEdition.java
                        ? const Color(0xFFD97706)
                        : const Color(0xFF15803D);
                    final sub = isDl
                        ? '${rec.edition.label} • ${(rec.progress * 100).round()}%'
                        : '${rec.edition.label} • ${formatBytes(rec.totalBytes)}';

                    return IosSettingRow(
                      palette: p,
                      leading: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: tileColor,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        clipBehavior: Clip.antiAlias,
                        alignment: Alignment.center,
                        child: (rec.logoUrl != null && rec.logoUrl!.isNotEmpty)
                            ? CachedNetworkImage(
                                imageUrl: rec.logoUrl!,
                                fit: BoxFit.cover,
                                width: 28,
                                height: 28,
                              )
                            : const Icon(
                                Icons.inventory_2_outlined,
                                color: Colors.white,
                                size: 15,
                              ),
                      ),
                      title: rec.name,
                      subtitle: sub,
                      showChevron: true,
                      onTap: () => _openRecordSheet(context, rec),
                    );
                  }).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Seg2Tab extends StatelessWidget {
  final String label;
  final bool active;
  final CfPalette palette;
  final VoidCallback onTap;

  const _Seg2Tab({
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
            color: active ? palette.card : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: active
                ? const [
                    BoxShadow(
                      color: Color(0x28000000),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? palette.fg : palette.fg2,
              fontSize: 12,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
