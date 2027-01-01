import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_theme.dart';
import '../models/addon_models.dart';
import '../models/app_models.dart';
import '../providers/app_state.dart';
import '../widgets/edition_badge.dart';

/// AddonDetailScreen matching `craftforge_try.html` verbatim:
/// - 142px hero banner with `‹ Kembali` (.b-meta) and edition `.badge`
/// - 52x52 logo + title + `oleh author` + 3 `.tag` chips
/// - `RINGKASAN` card + compact file card (`filename`, `size`, status `.tag`)
/// - Action bar with `Gabung` + `Muat Turun (size)` transforming in-place into `.dl-prog` box
class AddonDetailScreen extends StatefulWidget {
  final AppState state;
  final AddonItem item;

  const AddonDetailScreen({
    super.key,
    required this.state,
    required this.item,
  });

  @override
  State<AddonDetailScreen> createState() => _AddonDetailScreenState();
}

class _AddonDetailScreenState extends State<AddonDetailScreen> {
  List<AddonFile> _files = [];
  AddonFile? _selectedFile;
  bool _loadingFiles = true;
  String? _fileError;

  @override
  void initState() {
    super.initState();
    _selectedFile = widget.item.latestFile;
    _loadFiles();
  }

  Future<void> _loadFiles() async {
    try {
      final fetched = await widget.state.fetchAddonFiles(widget.item.id);
      if (!mounted) return;
      setState(() {
        _files = fetched;
        if (_files.isNotEmpty) {
          _selectedFile = _files.first;
        }
        _loadingFiles = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingFiles = false;
        if (_selectedFile == null) {
          _fileError = 'Gagal memuatkan senarai fail.';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final s = widget.state;
        final p = s.palette;
        final item = widget.item;
        final activeFile = _selectedFile;
        final rec = activeFile != null
            ? s.findDownloadForFile(item.id, activeFile.id)
            : null;
        final fileStatusText = rec == null
            ? 'Terbaharu'
            : rec.status == DownloadStatus.downloading
                ? '${(rec.progress * 100).round()}%'
                : rec.status == DownloadStatus.completed
                    ? 'Selesai'
                    : 'Terhenti';

        return Scaffold(
          backgroundColor: p.bg,
          body: Column(
            children: [
              // Compact 142px hero banner matching HTML
              SizedBox(
                height: 142 + MediaQuery.of(context).padding.top,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if ((item.bannerUrl ?? item.logoUrl) != null)
                      CachedNetworkImage(
                        imageUrl: item.bannerUrl ?? item.logoUrl!,
                        fit: BoxFit.cover,
                        placeholder: (_, _) => Container(color: p.card2),
                        errorWidget: (_, _, _) => Container(color: p.card2),
                      )
                    else
                      Container(color: p.card2),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.25),
                            Colors.transparent,
                            p.bg.withValues(alpha: 0.4),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 10,
                      left: 14,
                      right: 14,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x8F000000),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: const Color(0x33FFFFFF),
                                ),
                              ),
                              child: const Text(
                                '‹ Kembali',
                                style: TextStyle(
                                  color: Color(0xFFE4E4E7),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              if (item.webUrl != null && item.webUrl!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: GestureDetector(
                                    onTap: () {
                                      final uri = Uri.tryParse(item.webUrl!);
                                      if (uri == null ||
                                          uri.scheme != 'https' ||
                                          uri.host.isEmpty) {
                                        return;
                                      }
                                      launchUrl(
                                        uri,
                                        mode: LaunchMode.externalApplication,
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        color: const Color(0x8F000000),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: const Color(0x33FFFFFF),
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.open_in_new_rounded,
                                        color: Color(0xFFE4E4E7),
                                        size: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              EditionBadge(
                                edition: item.edition,
                                palette: p,
                                onOverlay: true,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: p.card2,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: p.line),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: (item.logoUrl != null &&
                                  item.logoUrl!.isNotEmpty)
                              ? CachedNetworkImage(
                                  imageUrl: item.logoUrl!,
                                  fit: BoxFit.cover,
                                )
                              : Icon(
                                  Icons.extension_rounded,
                                  color: p.fg3,
                                  size: 24,
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.fg,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'oleh ${item.author}',
                                style: TextStyle(
                                  color: p.fg2,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 5,
                                runSpacing: 5,
                                children: [
                                  InfoTag(
                                    text: 'MC ${activeFile?.primaryVersion ?? item.versionBadge}',
                                    palette: p,
                                  ),
                                  for (final loader in item.displayLoaders)
                                    InfoTag(text: loader, palette: p),
                                  InfoTag(
                                    text: item.formattedDownloads,
                                    palette: p,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Exact HTML RINGKASAN card
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RINGKASAN',
                            style: TextStyle(
                              color: p.fg3,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.55,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            item.summary.isNotEmpty
                                ? item.summary
                                : 'Tiada penerangan tambahan disediakan.',
                            style: TextStyle(
                              color: p.fg2,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Compact active file card matching HTML
                    if (activeFile != null)
                      Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: p.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.line),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activeFile.fileName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: p.fg,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    activeFile.formattedSize,
                                    style: TextStyle(
                                      color: p.fg3,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            InfoTag(text: fileStatusText, palette: p),
                          ],
                        ),
                      ),
                    if (_loadingFiles && _files.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: p.accent,
                            ),
                          ),
                        ),
                      )
                    else if (_fileError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          _fileError!,
                          style: TextStyle(color: p.danger, fontSize: 12.5),
                        ),
                      )
                    else if (_files.length > 1) ...[
                      const SizedBox(height: 14),
                      Text(
                        'VERSI LAIN',
                        style: TextStyle(
                          color: p.fg3,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.45,
                        ),
                      ),
                      const SizedBox(height: 7),
                      ..._files.take(5).map((f) {
                        final selected = activeFile?.id == f.id;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedFile = f),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 7),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: selected ? p.card2 : p.card,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected ? p.accent : p.line,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${f.displayName} • ${f.primaryVersion}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: p.fg,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  f.formattedSize,
                                  style: TextStyle(color: p.fg3, fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
              // Exact HTML `.action-bar` with in-place `.dl-prog` box!
              Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  11,
                  16,
                  12 + MediaQuery.of(context).padding.bottom,
                ),
                decoration: BoxDecoration(
                  color: p.bg,
                  border: Border(top: BorderSide(color: p.line)),
                ),
                child: _buildActionArea(context, s, p, item, activeFile, rec),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActionArea(
    BuildContext context,
    AppState s,
    CfPalette p,
    AddonItem item,
    AddonFile? activeFile,
    DownloadRecord? rec,
  ) {
    if (activeFile == null) {
      return Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.card2,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Text(
          'Tiada fail muat turun tersedia',
          style: TextStyle(color: p.fg2, fontWeight: FontWeight.w700),
        ),
      );
    }

    if (rec != null && rec.status == DownloadStatus.downloading) {
      final pct = (rec.progress * 100).round();
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: p.lineStrong),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Memuat turun... $pct%',
                  style: TextStyle(
                    color: p.fg,
                    fontSize: 11.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${formatBytes(rec.receivedBytes)} / ${formatBytes(rec.totalBytes)}',
                  style: TextStyle(color: p.fg3, fontSize: 11.5),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: rec.totalBytes > 0 ? rec.progress : null,
                      minHeight: 6,
                      backgroundColor: p.card2,
                      valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => s.cancelDownload(rec.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: p.lineStrong),
                    ),
                    child: Text(
                      '✕',
                      style: TextStyle(
                        color: p.fg,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final isDone = rec != null && rec.status == DownloadStatus.completed;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (rec != null &&
            rec.status == DownloadStatus.failed &&
            rec.errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Text(
              rec.errorMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.danger,
                fontSize: 11.8,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        Row(
          children: [
            SizedBox(
              height: 46,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: p.card,
                  side: BorderSide(color: p.lineStrong),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: () {
                  if (isDone && !s.selectedMergeIds.contains(rec.id)) {
                    s.toggleMergeSelection(rec.id);
                  }
                  s.setActiveTab(2);
                  Navigator.of(context).pop();
                },
                child: Text(
                  'Gabung',
                  style: TextStyle(
                    color: p.fg,
                    fontSize: 12.8,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SizedBox(
                height: 46,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  onPressed: isDone
                      ? () async {
                          try {
                            await s.openInMinecraft(rec);
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('$e'),
                                  action: item.edition == MinecraftEdition.bedrock
                                      ? SnackBarAction(
                                          label: 'Kongsi',
                                          onPressed: () => s.shareDownload(rec),
                                        )
                                      : null,
                                ),
                              );
                            }
                          }
                        }
                      : () async {
                          try {
                            final res = await s.startDownload(item, activeFile);
                            if (context.mounted &&
                                res.status == DownloadStatus.failed &&
                                res.errorMessage != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(res.errorMessage!)),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Muat turun gagal: $e'),
                                ),
                              );
                            }
                          }
                        },
                  child: Text(
                    isDone
                        ? (item.edition == MinecraftEdition.java
                            ? 'Kongsi .jar'
                            : 'Buka di Minecraft')
                        : 'Muat Turun (${activeFile.formattedSize})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
