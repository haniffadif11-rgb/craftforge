import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_theme.dart';
import '../models/addon_models.dart';
import '../models/app_models.dart';
import '../providers/app_state.dart';
import '../widgets/edition_badge.dart';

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

        return Scaffold(
          backgroundColor: p.bg,
          body: Stack(
            children: [
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverAppBar(
                    expandedHeight: 164,
                    pinned: true,
                    backgroundColor: p.bg,
                    leading: Padding(
                      padding: const EdgeInsets.all(8),
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Color(0x99000000),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Colors.white,
                            size: 17,
                          ),
                        ),
                      ),
                    ),
                    actions: [
                      if (item.webUrl != null && item.webUrl!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: GestureDetector(
                            onTap: () => launchUrl(
                              Uri.parse(item.webUrl!),
                              mode: LaunchMode.externalApplication,
                            ),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: const BoxDecoration(
                                color: Color(0x99000000),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.open_in_new_rounded,
                                color: Colors.white,
                                size: 17,
                              ),
                            ),
                          ),
                        ),
                    ],
                    flexibleSpace: FlexibleSpaceBar(
                      background: Stack(
                        fit: StackFit.expand,
                        children: [
                          if ((item.bannerUrl ?? item.logoUrl) != null)
                            CachedNetworkImage(
                              imageUrl: item.bannerUrl ?? item.logoUrl!,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(color: p.card2),
                              errorWidget: (_, __, ___) =>
                                  Container(color: p.card2),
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
                                  p.bg,
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 132),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: p.card2,
                                  borderRadius: BorderRadius.circular(16),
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
                                        size: 28,
                                      ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        EditionBadge(
                                          edition: item.edition,
                                          palette: p,
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: p.card2,
                                            borderRadius:
                                                BorderRadius.circular(99),
                                          ),
                                          child: Text(
                                            item.typeBadge,
                                            style: TextStyle(
                                              color: p.fg,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 7),
                                    Text(
                                      item.name,
                                      style: TextStyle(
                                        color: p.fg,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.5,
                                        height: 1.15,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'oleh ${item.author}',
                                      style: TextStyle(
                                        color: p.fg2,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          // Stats row
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 13,
                            ),
                            decoration: BoxDecoration(
                              color: p.card,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: p.line),
                            ),
                            child: Row(
                              children: [
                                _StatCell(
                                  label: 'MUAT TURUN',
                                  value: item.formattedDownloads,
                                  palette: p,
                                ),
                                _StatCell(
                                  label: 'SAIZ FAIL',
                                  value: activeFile?.formattedSize ?? '—',
                                  palette: p,
                                ),
                                _StatCell(
                                  label: 'VERSI MC',
                                  value: activeFile?.primaryVersion ?? '—',
                                  palette: p,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Penerangan',
                            style: TextStyle(
                              color: p.fg,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            item.summary.isNotEmpty
                                ? item.summary
                                : 'Tiada penerangan tambahan disediakan.',
                            style: TextStyle(
                              color: p.fg2,
                              fontSize: 13.8,
                              height: 1.52,
                            ),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            'Pilih Fail Versi',
                            style: TextStyle(
                              color: p.fg,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (_loadingFiles && _files.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: p.accent,
                                ),
                              ),
                            )
                          else if (_fileError != null)
                            Text(
                              _fileError!,
                              style: TextStyle(color: p.danger, fontSize: 13),
                            )
                          else
                            ...(_files.isNotEmpty
                                    ? _files.take(6).toList()
                                    : [if (activeFile != null) activeFile])
                                .map((f) {
                              final selected = activeFile?.id == f.id;
                              return GestureDetector(
                                onTap: () => setState(() => _selectedFile = f),
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: selected ? p.card2 : p.card,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: selected ? p.accent : p.line,
                                      width: selected ? 1.3 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        selected
                                            ? Icons.radio_button_checked_rounded
                                            : Icons.radio_button_off_rounded,
                                        color: selected ? p.accent : p.fg3,
                                        size: 19,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              f.displayName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: p.fg,
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${f.primaryVersion}  •  ${f.formattedSize}',
                                              style: TextStyle(
                                                color: p.fg3,
                                                fontSize: 11.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              // Bottom action bar with IN-PLACE live download progress
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    14 + MediaQuery.of(context).padding.bottom,
                  ),
                  decoration: BoxDecoration(
                    color: p.card.withValues(alpha: 0.96),
                    border: Border(top: BorderSide(color: p.line)),
                  ),
                  child: _buildActionArea(context, s, p, item, activeFile, rec),
                ),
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
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.card2,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          'Tiada fail muat turun tersedia',
          style: TextStyle(color: p.fg2, fontWeight: FontWeight.w700),
        ),
      );
    }

    // In-place live download progress inside Detail action bar!
    if (rec != null && rec.status == DownloadStatus.downloading) {
      final pct = (rec.progress * 100).round();
      final speedMb = (rec.speedBytesPerSec / (1024 * 1024)).toStringAsFixed(1);
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Memuat turun... $pct%  (${formatBytes(rec.receivedBytes)} / ${formatBytes(rec.totalBytes)}  •  $speedMb MB/s)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.fg,
                    fontSize: 12.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => s.cancelDownload(rec.id),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: p.danger.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    'Batal',
                    style: TextStyle(
                      color: p.danger,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: rec.totalBytes > 0 ? rec.progress : null,
              minHeight: 7,
              backgroundColor: p.card2,
              valueColor: AlwaysStoppedAnimation<Color>(p.accent),
            ),
          ),
        ],
      );
    }

    if (rec != null && rec.status == DownloadStatus.completed) {
      final inMerger = s.selectedMergeIds.contains(rec.id);
      return Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 48,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: p.accent,
                  foregroundColor: p.onAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () async {
                  try {
                    await s.shareDownload(rec);
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Gagal membuka fail: $e')),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.ios_share_rounded, size: 18),
                label: const Text(
                  'Buka / Kongsi',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 48,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                backgroundColor: inMerger ? p.card2 : p.bg,
                side: BorderSide(color: inMerger ? p.accent : p.lineStrong),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                s.toggleMergeSelection(rec.id);
                if (!inMerger) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Ditambah ke senarai Gabung.'),
                    ),
                  );
                }
              },
              child: Text(
                inMerger ? 'Dalam Gabung' : '+ Gabung',
                style: TextStyle(
                  color: inMerger ? p.accent : p.fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (rec != null &&
            rec.status == DownloadStatus.failed &&
            rec.errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              rec.errorMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.danger,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        Row(
          children: [
            SizedBox(
              height: 48,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: p.card,
                  side: BorderSide(color: p.lineStrong),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                onPressed: () {
                  s.setActiveTab(2);
                  Navigator.of(context).pop();
                },
                child: Text(
                  'Gabung',
                  style: TextStyle(
                    color: p.fg,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: SizedBox(
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  onPressed: () => s.startDownload(item, activeFile),
                  child: Text(
                    'Muat Turun (${activeFile.formattedSize})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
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

class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  final CfPalette palette;

  const _StatCell({
    required this.label,
    required this.value,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.fg,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: palette.fg3,
              fontSize: 9.8,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
