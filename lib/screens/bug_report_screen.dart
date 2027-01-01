import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../core/constants.dart';
import '../models/app_models.dart';
import '../providers/app_state.dart';

/// BugReportScreen matching `craftforge_try.html` with in-page Sent Confirmation card.
class BugReportScreen extends StatefulWidget {
  final AppState state;

  const BugReportScreen({super.key, required this.state});

  @override
  State<BugReportScreen> createState() => _BugReportScreenState();
}

class _BugReportScreenState extends State<BugReportScreen> {
  static const _categories = <String>[
    'Muat Turun',
    'Gabung',
    'Log Masuk',
    'Paparan',
    'Lain-lain',
  ];

  String _category = _categories.first;
  final _titleCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  final List<String> _attachments = [];
  bool _submitting = false;
  BugReportEntry? _submitted;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickMedia() async {
    if (_attachments.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maksimum 3 lampiran sahaja.')),
      );
      return;
    }
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.media,
        allowMultiple: true,
      );
      if (res == null) return;
      const allowed = {'png', 'jpg', 'jpeg', 'webp', 'gif', 'mp4', 'mov', 'webm'};
      var skipped = 0;
      setState(() {
        for (final f in res.files) {
          if (_attachments.length >= 3) break;
          final path = f.path;
          if (path == null) continue;
          final ext = p.extension(path).replaceFirst('.', '').toLowerCase();
          if (ext.isNotEmpty && !allowed.contains(ext)) {
            skipped++;
            continue;
          }
          if (!_attachments.contains(path)) {
            _attachments.add(path);
          }
        }
      });
      if (skipped > 0 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Hanya fail gambar atau video disokong.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuka pemilih media: $e')),
        );
      }
    }
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    final reason = _reasonCtrl.text.trim();
    if (title.isEmpty || reason.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sila isi tajuk ringkas dan penerangan masalah.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final entry = await widget.state.submitBugReport(
        category: _category,
        title: title,
        reason: reason,
        attachmentPaths: _attachments,
      );
      if (!mounted) return;
      setState(() {
        _submitted = entry;
        _titleCtrl.clear();
        _reasonCtrl.clear();
        _attachments.clear();
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  bool _isVideo(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.mp4') || lower.endsWith('.mov');
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.state.palette;
    final submitted = _submitted;

    return Scaffold(
      backgroundColor: pal.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Exact HTML header: `‹ Tetapan` | `Lapor Bug`
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Text(
                      '‹ Tetapan',
                      style: TextStyle(
                        color: pal.accent,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Lapor Bug',
                    style: TextStyle(
                      color: pal.fg,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 68),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  if (submitted != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 26,
                      ),
                      decoration: BoxDecoration(
                        color: pal.card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: pal.line),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: pal.accent,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.check_rounded,
                              color: pal.onAccent,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Laporan Berjaya Dihantar',
                            style: TextStyle(
                              color: pal.fg,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: pal.card2,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '#CF-${submitted.id.length > 6 ? submitted.id.substring(0, 6).toUpperCase() : submitted.id.toUpperCase()}',
                              style: TextStyle(
                                color: pal.fg,
                                fontSize: 11.8,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            submitted.syncedToFirestore
                                ? 'Laporan beserta lampiran anda telah dimasukkan ke barisan App Admin untuk semakan.'
                                : 'Laporan disimpan tempatan (pelayan tidak dapat dicapai buat masa ini).',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: pal.fg2,
                              fontSize: 12.6,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: pal.lineStrong),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            onPressed: () => setState(() => _submitted = null),
                            child: Text(
                              'Hantar Laporan Lain',
                              style: TextStyle(
                                color: pal.fg,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    Text(
                      'KATEGORI MASALAH',
                      style: TextStyle(
                        color: pal.fg3,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: _categories.map((cat) {
                        final active = _category == cat;
                        return GestureDetector(
                          onTap: () => setState(() => _category = cat),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 7.5,
                            ),
                            decoration: BoxDecoration(
                              color: active ? pal.accent : pal.card,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: active ? pal.accent : pal.line,
                              ),
                            ),
                            child: Text(
                              cat,
                              style: TextStyle(
                                color: active ? pal.onAccent : pal.fg2,
                                fontSize: 12.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'LAMPIRAN GAMBAR ATAU VIDEO',
                      style: TextStyle(
                        color: pal.fg3,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: _pickMedia,
                      child: CustomPaint(
                        painter: _DashedBorderPainter(
                          color: pal.lineStrong,
                          radius: 14,
                        ),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            vertical: 17,
                            horizontal: 14,
                          ),
                          decoration: BoxDecoration(
                            color: pal.card,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                color: pal.fg2,
                                size: 24,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Tambah Gambar atau Video Bug',
                                style: TextStyle(
                                  color: pal.fg,
                                  fontSize: 12.6,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'PNG, JPG, atau MP4 (maksimum 3 fail)',
                                style: TextStyle(color: pal.fg3, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_attachments.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 9,
                        runSpacing: 9,
                        children: _attachments.map((filePath) {
                          final video = _isVideo(filePath);
                          return Stack(
                            children: [
                              Container(
                                width: 88,
                                height: 88,
                                decoration: BoxDecoration(
                                  color: pal.card,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: pal.line),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: video
                                    ? Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.videocam_rounded,
                                            color: pal.fg,
                                            size: 24,
                                          ),
                                          Text(
                                            p.basename(filePath),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: pal.fg2,
                                              fontSize: 9,
                                            ),
                                          ),
                                        ],
                                      )
                                    : Image.file(
                                        File(filePath),
                                        fit: BoxFit.cover,
                                      ),
                              ),
                              Positioned(
                                top: 3,
                                right: 3,
                                child: GestureDetector(
                                  onTap: () => setState(
                                    () => _attachments.remove(filePath),
                                  ),
                                  child: Container(
                                    width: 20,
                                    height: 20,
                                    decoration: const BoxDecoration(
                                      color: Color(0xCC000000),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      color: Colors.white,
                                      size: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      'TAJUK RINGKAS',
                      style: TextStyle(
                        color: pal.fg3,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 7),
                    TextField(
                      controller: _titleCtrl,
                      style: TextStyle(color: pal.fg, fontSize: 13.8),
                      decoration: InputDecoration(
                        hintText: 'Contoh: Gabung addon terhenti pada 80%',
                        hintStyle: TextStyle(color: pal.fg3),
                        filled: true,
                        fillColor: pal.card,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: pal.line),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: pal.line),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'ALASAN / PENERANGAN BUG',
                      style: TextStyle(
                        color: pal.fg3,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 7),
                    TextField(
                      controller: _reasonCtrl,
                      maxLines: 4,
                      style: TextStyle(color: pal.fg, fontSize: 13.8),
                      decoration: InputDecoration(
                        hintText: 'Terangkan langkah yang berlaku sebelum bug muncul...',
                        hintStyle: TextStyle(color: pal.fg3),
                        filled: true,
                        fillColor: pal.card,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: pal.line),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: pal.line),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: pal.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: pal.line),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Dihantar terus ke App Admin',
                            style: TextStyle(
                              color: pal.fg2,
                              fontSize: 12.2,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: pal.card2,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'v${AppConstants.appVersion} • ${widget.state.displayMode.name.toUpperCase()}',
                              style: TextStyle(
                                color: pal.fg2,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: pal.accent,
                          foregroundColor: pal.onAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? SizedBox(
                                width: 19,
                                height: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: pal.onAccent,
                                ),
                              )
                            : const Text(
                                'Hantar Laporan Bug',
                                style: TextStyle(
                                  fontSize: 14.2,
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
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(radius),
        ),
      );
    const dashLen = 6.0;
    const gapLen = 4.5;
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final end = (dist + dashLen).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(dist, end), paint);
        dist += dashLen + gapLen;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}

