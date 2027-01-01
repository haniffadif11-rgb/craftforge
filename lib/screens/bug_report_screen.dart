import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../core/constants.dart';
import '../providers/app_state.dart';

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
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp', 'mp4', 'mov'],
      allowMultiple: true,
    );
    if (res == null) return;
    setState(() {
      for (final f in res.files) {
        if (_attachments.length >= 3) break;
        if (f.path != null && !_attachments.contains(f.path)) {
          _attachments.add(f.path!);
        }
      }
    });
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            entry.syncedToFirestore
                ? 'Laporan berjaya dihantar ke baris gilir admin.'
                : 'Laporan disimpan tempatan (gagal segerak ke pelayan buat masa ini).',
          ),
        ),
      );
      Navigator.of(context).pop();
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

    return Scaffold(
      backgroundColor: pal.bg,
      appBar: AppBar(
        backgroundColor: pal.bg,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: pal.fg, size: 19),
        ),
        title: Text(
          'Lapor Bug',
          style: TextStyle(
            color: pal.fg,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Text(
              'Kategori Masalah',
              style: TextStyle(
                color: pal.fg,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categories.map((cat) {
                final active = _category == cat;
                return GestureDetector(
                  onTap: () => setState(() => _category = cat),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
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
                        fontSize: 12.6,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Gambar / Video Bukti (${_attachments.length}/3)',
                    style: TextStyle(
                      color: pal.fg,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _pickMedia,
                  icon: Icon(Icons.add_photo_alternate_outlined, color: pal.fg, size: 18),
                  label: Text(
                    'Tambah',
                    style: TextStyle(color: pal.fg, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            if (_attachments.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _attachments.map((filePath) {
                  final video = _isVideo(filePath);
                  return Stack(
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: pal.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: pal.line),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: video
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.videocam_rounded,
                                    color: pal.fg,
                                    size: 28,
                                  ),
                                  const SizedBox(height: 4),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: Text(
                                      p.basename(filePath),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: pal.fg2,
                                        fontSize: 9.5,
                                      ),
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
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _attachments.remove(filePath)),
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              color: Color(0xCC000000),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                              size: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ] else
              GestureDetector(
                onTap: _pickMedia,
                child: Container(
                  height: 82,
                  decoration: BoxDecoration(
                    color: pal.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: pal.line),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Tekan untuk lampirkan tangkapan skrin atau video (.png/.jpg/.mp4)',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: pal.fg3, fontSize: 12.5),
                  ),
                ),
              ),
            const SizedBox(height: 20),
            Text(
              'Tajuk Ringkas',
              style: TextStyle(
                color: pal.fg,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _titleCtrl,
              style: TextStyle(color: pal.fg, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Contoh: Gagal muat turun fail addon besar',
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
            const SizedBox(height: 16),
            Text(
              'Alasan / Penerangan Masalah',
              style: TextStyle(
                color: pal.fg,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _reasonCtrl,
              maxLines: 5,
              style: TextStyle(color: pal.fg, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Terangkan langkah bagaimana bug ini berlaku...',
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: pal.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: pal.line),
              ),
              child: Text(
                'Maklumat automatik disertakan: CraftForge v${AppConstants.appVersion}  •  Mod ${widget.state.displayMode.name.toUpperCase()}',
                style: TextStyle(color: pal.fg3, fontSize: 11.8),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: pal.accent,
                  foregroundColor: pal.onAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: pal.onAccent,
                        ),
                      )
                    : const Text(
                        'Hantar Laporan',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
