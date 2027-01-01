import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/env_config.dart';
import '../models/addon_models.dart';
import '../models/app_models.dart';
import '../services/addon_merger_service.dart';
import '../services/auth_service.dart';
import '../services/curseforge_service.dart';
import '../services/download_notification_service.dart';
import '../services/download_service.dart';
import '../services/firestore_service.dart';

enum AppRoutePhase { booting, login, welcome, home }

class AppState extends ChangeNotifier {
  static const _prefDisplayMode = 'cf_display_mode';
  static const _prefAccentStyle = 'cf_accent_style';

  final AuthService authService;
  final CurseForgeService curseForgeService;
  final DownloadService downloadService;
  final FirestoreService firestoreService;

  AppState({
    AuthService? authService,
    CurseForgeService? curseForgeService,
    DownloadService? downloadService,
    FirestoreService? firestoreService,
  })  : authService = authService ?? AuthService(),
        curseForgeService = curseForgeService ?? CurseForgeService(),
        firestoreService = firestoreService ?? FirestoreService(),
        downloadService = downloadService ??
            DownloadService(
              curseForge: curseForgeService ?? CurseForgeService(),
            );

  // Theme
  AppDisplayMode _displayMode = AppDisplayMode.oled;
  AppAccentStyle _accentStyle = AppAccentStyle.mono;
  AppDisplayMode get displayMode => _displayMode;
  AppAccentStyle get accentStyle => _accentStyle;
  CfPalette get palette => CfPalette(
        isLight: _displayMode == AppDisplayMode.light,
        style: _accentStyle,
      );

  // Navigation / Auth phase
  AppRoutePhase _phase = AppRoutePhase.booting;
  AppRoutePhase get phase => _phase;
  int _activeTab = 0;
  int get activeTab => _activeTab;

  UserProfile? _user;
  UserProfile? get user => _user;
  bool _isAuthBusy = false;
  bool get isAuthBusy => _isAuthBusy;

  // Explore / Catalog state
  String _searchQuery = '';
  MinecraftEdition? _selectedEdition; // null = Semua
  AddonCategory _selectedCategory = AddonCategory.all;
  List<AddonItem> _catalogItems = [];
  bool _isLoadingCatalog = false;
  bool _isLoadingMore = false;
  bool _hasMoreCatalog = true;
  int _catalogPage = 0;
  String? _catalogError;
  Timer? _searchDebounce;

  String get searchQuery => _searchQuery;
  MinecraftEdition? get selectedEdition => _selectedEdition;
  AddonCategory get selectedCategory => _selectedCategory;
  List<AddonItem> get catalogItems => List.unmodifiable(_catalogItems);
  bool get isLoadingCatalog => _isLoadingCatalog;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMoreCatalog => _hasMoreCatalog;
  String? get catalogError => _catalogError;

  // Downloads state
  List<DownloadRecord> _downloads = [];
  List<DownloadRecord> get downloads => List.unmodifiable(_downloads);
  int get activeDownloadsCount =>
      _downloads.where((d) => d.status == DownloadStatus.downloading).length;
  int _storageBytes = 0;
  int get storageBytes => _storageBytes;

  // Merger state
  final Set<String> _selectedMergeIds = {};
  Set<String> get selectedMergeIds => Set.unmodifiable(_selectedMergeIds);
  MergeMode _mergeMode = MergeMode.bundle;
  MergeMode get mergeMode => _mergeMode;
  ConflictResolution _conflictResolution = ConflictResolution.keepLast;
  ConflictResolution get conflictResolution => _conflictResolution;
  bool _isMerging = false;
  bool get isMerging => _isMerging;
  String? _mergeError;
  String? get mergeError => _mergeError;
  MergeReport? _lastMergeReport;
  MergeReport? get lastMergeReport => _lastMergeReport;

  // Bug reports submitted during session (mirror of Firestore confirmation)
  final List<BugReportEntry> _submittedReports = [];
  List<BugReportEntry> get submittedReports =>
      List.unmodifiable(_submittedReports);

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final modeStr = prefs.getString(_prefDisplayMode);
    final styleStr = prefs.getString(_prefAccentStyle);
    if (modeStr == AppDisplayMode.light.name) {
      _displayMode = AppDisplayMode.light;
    }
    if (styleStr == AppAccentStyle.emerald.name) {
      _accentStyle = AppAccentStyle.emerald;
    }

    _downloads = List<DownloadRecord>.from(await downloadService.loadHistory());
    _storageBytes = await downloadService.calculateStorageBytes();

    DownloadNotificationService.registerHandlers(
      onCancelFromNotification: (recordId) => cancelDownload(recordId),
      onOpenDownloadsTab: () => setActiveTab(1),
    );

    _user = await authService.restoreSession();
    _phase = _user != null ? AppRoutePhase.home : AppRoutePhase.login;
    notifyListeners();

    if (_user != null) {
      unawaited(loadCatalog(reset: true));
    }
  }

  void setActiveTab(int index) {
    if (_activeTab == index) return;
    _activeTab = index;
    notifyListeners();
  }

  // ---- Theme ----
  Future<void> toggleDisplayMode() async {
    final next = _displayMode == AppDisplayMode.oled
        ? AppDisplayMode.light
        : AppDisplayMode.oled;
    await setDisplayMode(next);
  }

  Future<void> setDisplayMode(AppDisplayMode mode) async {
    if (_displayMode == mode) return;
    _displayMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefDisplayMode, mode.name);
    if (_user != null) {
      unawaited(
        firestoreService.syncPreferences(
          displayMode: _displayMode,
          accentStyle: _accentStyle,
          email: _user!.email,
        ),
      );
    }
  }

  Future<void> setAccentStyle(AppAccentStyle style) async {
    if (_accentStyle == style) return;
    _accentStyle = style;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefAccentStyle, style.name);
    if (_user != null) {
      unawaited(
        firestoreService.syncPreferences(
          displayMode: _displayMode,
          accentStyle: _accentStyle,
          email: _user!.email,
        ),
      );
    }
  }

  // ---- Auth ----
  Future<void> _onAuthenticated(UserProfile profile) async {
    _user = profile;
    _phase = AppRoutePhase.welcome;
    _activeTab = 0;
    notifyListeners();

    unawaited(
      firestoreService.upsertUserProfile(
        profile: profile,
        displayMode: _displayMode,
        accentStyle: _accentStyle,
      ),
    );
    unawaited(loadCatalog(reset: true));
  }

  void finishWelcome() {
    if (_phase == AppRoutePhase.welcome) {
      _phase = AppRoutePhase.home;
      notifyListeners();
    }
  }

  Future<void> signInWithGoogle() async {
    _isAuthBusy = true;
    notifyListeners();
    try {
      final profile = await authService.signInWithGoogle();
      await _onAuthenticated(profile);
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<DeviceCodeSession> startGithubDeviceFlow() {
    return authService.startGithubDeviceFlow();
  }

  Future<void> completeGithubDeviceFlow(
    DeviceCodeSession session, {
    required bool Function() isCancelled,
  }) async {
    _isAuthBusy = true;
    notifyListeners();
    try {
      final profile = await authService.pollGithubDeviceFlow(
        session,
        isCancelled: isCancelled,
      );
      await _onAuthenticated(profile);
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<void> signInWithDiscord() async {
    _isAuthBusy = true;
    notifyListeners();
    try {
      final profile = await authService.signInWithDiscord();
      await _onAuthenticated(profile);
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<void> requestGmailOtp({
    required String email,
    required String password,
  }) async {
    _isAuthBusy = true;
    notifyListeners();
    try {
      await authService.requestGmailOtp(email: email, password: password);
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<void> verifyGmailOtp({
    required String email,
    required String otp,
  }) async {
    _isAuthBusy = true;
    notifyListeners();
    try {
      final profile = await authService.verifyGmailOtp(email: email, otp: otp);
      await _onAuthenticated(profile);
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await authService.signOut();
    _user = null;
    _phase = AppRoutePhase.login;
    _activeTab = 0;
    _selectedMergeIds.clear();
    _lastMergeReport = null;
    notifyListeners();
  }

  // ---- CurseForge Catalog ----
  void updateSearchQuery(String query) {
    _searchQuery = query;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 420), () {
      unawaited(loadCatalog(reset: true));
    });
    notifyListeners();
  }

  void setEditionFilter(MinecraftEdition? edition) {
    if (_selectedEdition == edition) return;
    _selectedEdition = edition;
    notifyListeners();
    unawaited(loadCatalog(reset: true));
  }

  void setCategoryFilter(AddonCategory category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
    unawaited(loadCatalog(reset: true));
  }

  Future<void> loadCatalog({bool reset = false}) async {
    if (reset) {
      _catalogPage = 0;
      _hasMoreCatalog = true;
      _catalogError = null;
      _isLoadingCatalog = true;
      notifyListeners();
    } else {
      if (_isLoadingMore || !_hasMoreCatalog || _isLoadingCatalog) return;
      _isLoadingMore = true;
      notifyListeners();
    }

    try {
      const pageSize = 20;
      final fetched = await curseForgeService.search(
        query: _searchQuery,
        edition: _selectedEdition,
        category: _selectedCategory,
        pageIndex: _catalogPage,
        pageSize: pageSize,
      );
      if (reset) {
        _catalogItems = fetched;
      } else {
        final existingIds =
            _catalogItems.map((e) => '${e.edition.name}:${e.id}').toSet();
        for (final item in fetched) {
          if (existingIds.add('${item.edition.name}:${item.id}')) {
            _catalogItems.add(item);
          }
        }
      }
      _hasMoreCatalog = fetched.length >= pageSize ~/ 2 && fetched.isNotEmpty;
      _catalogPage += 1;
      _catalogError = null;
    } on CurseForgeException catch (e) {
      _catalogError = e.message;
      if (reset) _catalogItems = [];
    } catch (_) {
      _catalogError = 'Gagal memuat turun katalog. Sila cuba lagi.';
      if (reset) _catalogItems = [];
    } finally {
      _isLoadingCatalog = false;
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<List<AddonFile>> fetchAddonFiles(int modId) {
    return curseForgeService.fetchFiles(modId);
  }

  // ---- Downloads ----
  DownloadRecord? findDownloadForFile(int modId, int fileId) {
    for (final rec in _downloads) {
      if (rec.modId == modId && rec.fileId == fileId) {
        return rec;
      }
    }
    return null;
  }

  Future<DownloadRecord> startDownload(AddonItem addon, AddonFile file) async {
    final recordId = '${addon.id}_${file.id}';
    final existingIdx = _downloads.indexWhere((d) => d.id == recordId);
    if (existingIdx >= 0 &&
        _downloads[existingIdx].status == DownloadStatus.downloading) {
      return _downloads[existingIdx];
    }
    _downloads = List<DownloadRecord>.from(_downloads)
      ..removeWhere((d) => d.id == recordId);

    final finalRecord = await downloadService.downloadAddonFile(
      addon: addon,
      file: file,
      recordId: recordId,
      onProgress: (updated) {
        final list = List<DownloadRecord>.from(_downloads);
        final idx = list.indexWhere((d) => d.id == recordId);
        if (idx >= 0) {
          list[idx] = updated;
        } else {
          list.insert(0, updated);
        }
        _downloads = list;
        notifyListeners();
      },
    );

    await downloadService.saveHistory(_downloads);
    _storageBytes = await downloadService.calculateStorageBytes();
    notifyListeners();
    return finalRecord;
  }

  void cancelDownload(String recordId) {
    downloadService.cancelDownload(recordId);
  }

  Future<DownloadRecord?> importLocalFile() async {
    final rec = await downloadService.importLocalFile();
    if (rec != null) {
      _downloads = List<DownloadRecord>.from(_downloads)..insert(0, rec);
      await downloadService.saveHistory(_downloads);
      _storageBytes = await downloadService.calculateStorageBytes();
      notifyListeners();
    }
    return rec;
  }

  Future<void> openInMinecraft(DownloadRecord record) {
    if (record.edition == MinecraftEdition.java) {
      return shareDownload(record);
    }
    return downloadService.openInMinecraft(
      record.localPath,
      fileName: record.fileName,
    );
  }

  Future<void> shareDownload(DownloadRecord record) {
    return downloadService.shareOrOpenFile(
      record.localPath,
      subject: record.name,
    );
  }

  Future<void> deleteDownload(DownloadRecord record) async {
    _downloads = List<DownloadRecord>.from(_downloads)
      ..removeWhere((d) => d.id == record.id);
    _selectedMergeIds.remove(record.id);
    await downloadService.deleteLocalFile(record.localPath);
    await downloadService.saveHistory(_downloads);
    _storageBytes = await downloadService.calculateStorageBytes();
    notifyListeners();
  }

  Future<void> refreshStorage() async {
    _storageBytes = await downloadService.calculateStorageBytes();
    notifyListeners();
  }

  Future<void> clearAllLocalFiles() async {
    await downloadService.clearAllLocalFiles();
    _downloads = <DownloadRecord>[];
    _selectedMergeIds.clear();
    _lastMergeReport = null;
    await downloadService.saveHistory(_downloads);
    _storageBytes = 0;
    notifyListeners();
  }

  // ---- Merger ----
  List<DownloadRecord> get completedDownloads =>
      _downloads.where((d) => d.status == DownloadStatus.completed).toList();

  List<DownloadRecord> get selectedMergeRecords => completedDownloads
      .where((d) => _selectedMergeIds.contains(d.id))
      .toList();

  MinecraftEdition? get selectedMergeEdition {
    final editions = selectedMergeRecords.map((r) => r.edition).toSet();
    if (editions.length == 1) return editions.first;
    return null;
  }

  bool get hasEditionConflict =>
      selectedMergeRecords.map((r) => r.edition).toSet().length > 1;

  void setMergeMode(MergeMode mode) {
    if (_mergeMode == mode) return;
    _mergeMode = mode;
    notifyListeners();
  }

  void setConflictResolution(ConflictResolution res) {
    if (_conflictResolution == res) return;
    _conflictResolution = res;
    notifyListeners();
  }

  void toggleMergeSelection(String recordId) {
    if (!_selectedMergeIds.add(recordId)) {
      _selectedMergeIds.remove(recordId);
    }
    _mergeError = null;
    notifyListeners();
  }

  void clearMergeSelection() {
    _selectedMergeIds.clear();
    _mergeError = null;
    notifyListeners();
  }

  void clearMergeReport() {
    _lastMergeReport = null;
    notifyListeners();
  }

  Future<MergeReport?> runMerge({required String outputName}) async {
    final records = selectedMergeRecords;
    if (records.length < 2) {
      _mergeError = 'Pilih sekurang-kurangnya 2 fail untuk digabungkan.';
      notifyListeners();
      return null;
    }
    if (hasEditionConflict) {
      _mergeError =
          'Tidak boleh menggabungkan addon Bedrock dan mod Java sekali gus.';
      notifyListeners();
      return null;
    }

    _isMerging = true;
    _mergeError = null;
    _lastMergeReport = null;
    notifyListeners();

    try {
      final outDir = (await downloadService.mergedDir()).path;
      // Keep minimum visual duration so the multi-stage chamber feels deliberate
      final results = await Future.wait<dynamic>([
        AddonMergerService.mergeRecords(
          records: records,
          mode: _mergeMode,
          resolution: _conflictResolution,
          baseOutputName: outputName,
          outputDir: outDir,
        ),
        Future<void>.delayed(const Duration(milliseconds: 2200)),
      ]);
      final report = results.first as MergeReport;
      _lastMergeReport = report;

      final mergedRec = DownloadRecord(
        id: 'merged_${DateTime.now().millisecondsSinceEpoch}',
        modId: 0,
        fileId: 0,
        name: outputName.trim().isEmpty ? 'Modra Merged' : outputName.trim(),
        fileName: report.outputName,
        localPath: report.outputPath,
        edition: report.edition,
        typeBadge: report.mode == MergeMode.bundle ? 'Bundle' : 'Smart Merge',
        totalBytes: report.sizeBytes,
        receivedBytes: report.sizeBytes,
        speedBytesPerSec: 0,
        status: DownloadStatus.completed,
        createdAt: DateTime.now(),
        packSummary: '${report.packCount} pek • ${report.fileCount} fail',
      );
      _downloads.insert(0, mergedRec);
      await downloadService.saveHistory(_downloads);
      _storageBytes = await downloadService.calculateStorageBytes();

      unawaited(firestoreService.recordMergeHistory(report));
      return report;
    } on MergeException catch (e) {
      _mergeError = e.message;
      return null;
    } catch (e) {
      _mergeError = 'Gabungan gagal: $e';
      return null;
    } finally {
      _isMerging = false;
      notifyListeners();
    }
  }

  // ---- Bug Report ----
  Future<BugReportEntry> submitBugReport({
    required String category,
    required String title,
    required String reason,
    required List<String> attachmentPaths,
  }) async {
    final docs = await getApplicationDocumentsDirectory();
    final bugDir = Directory(p.join(docs.path, 'craftforge', 'bug_attachments'));
    if (!await bugDir.exists()) await bugDir.create(recursive: true);

    final copiedPaths = <String>[];
    final names = <String>[];
    for (final src in attachmentPaths.take(3)) {
      final f = File(src);
      if (await f.exists()) {
        final name = p.basename(src);
        final dest = p.join(
          bugDir.path,
          '${DateTime.now().millisecondsSinceEpoch}_$name',
        );
        await f.copy(dest);
        copiedPaths.add(dest);
        names.add(name);
      }
    }

    String? remoteId;
    var synced = false;
    try {
      remoteId = await firestoreService.submitBugReport(
        reporterName: _user?.displayName ?? 'Pengguna',
        category: category,
        title: title.trim(),
        reason: reason.trim(),
        attachmentNames: names,
        displayMode: _displayMode,
      );
      synced = remoteId != null;
    } catch (_) {
      // Surface cleanly while preserving local record
      synced = false;
    }

    // Also notify admin email (haniffadif11@gmail.com) via Resend backend when configured
    if (EnvConfig.hasOtpBackend) {
      try {
        await Dio().post<void>(
          '${EnvConfig.otpApiBaseUrl}/bug-report',
          data: {
            'reporterName': _user?.displayName ?? 'Pengguna',
            'category': category,
            'title': title.trim(),
            'reason': reason.trim(),
            'attachmentNames': names,
            'appVersion': AppConstants.appVersion,
            'displayMode': _displayMode.name,
          },
        );
        synced = true;
      } catch (_) {
        // Keep Firestore result intact if email relay is unreachable
      }
    }

    final entry = BugReportEntry(
      id: remoteId ?? 'local_${DateTime.now().millisecondsSinceEpoch}',
      category: category,
      title: title.trim(),
      reason: reason.trim(),
      attachmentPaths: copiedPaths,
      appVersion: AppConstants.appVersion,
      displayMode: _displayMode.name,
      createdAt: DateTime.now(),
      syncedToFirestore: synced,
    );
    _submittedReports.insert(0, entry);
    notifyListeners();
    return entry;
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
