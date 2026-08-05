import 'package:flutter/foundation.dart';

import '../models/claim.dart';
import '../models/claim_question.dart';
import '../models/item_report.dart';
import '../services/image_storage_service.dart';
import '../services/report_image_service.dart';
import '../services/report_supabase_service.dart';



/// Application-wide report list state.
///
/// All screens (feed, My Reports, profile statistics) consume this single
/// source of truth; every mutation calls [notifyListeners] so visible lists
/// rebuild automatically — no manual refresh calls after navigation.
class ReportProvider extends ChangeNotifier {
  ReportProvider({ReportSupabaseService? service, ImageStorageService? images})
    : _service = service ?? ReportSupabaseService(),
      _images = images ?? ImageStorageService();

  //final ReportService _service;
  final ReportSupabaseService _service;
  final ImageStorageService _images;

  List<ItemReport> _reports = [];
  String _keyword = '';
  String? _category;
  bool _showResolved = false;
  bool _loaded = false;

  String get keyword => _keyword;
  String? get category => _category;
  bool get showResolved => _showResolved;
  bool get isLoaded => _loaded;

  /// Every report, unfiltered — used by admin moderation.
  List<ItemReport> get allReports => List.unmodifiable(_reports);

  /// Active public-feed reports of one [status] after applying the live
  /// search keyword and category filter. Only lifecycle==active reports are
  /// shown publicly (feature: status system).
  List<ItemReport> byStatus(ReportStatus status) => _reports
      .where(
        (r) =>
            r.status == status &&
            //r.lifecycle == ReportLifecycle.active &&
            (_showResolved || r.lifecycle == ReportLifecycle.active) &&
            r.matches(_keyword, _category),
      )
      .toList();

  /// All reports created by [userId], for the My Reports screen (FR-13).
  List<ItemReport> byUser(int userId) =>
      _reports.where((r) => r.userId == userId).toList();

  /// A single report from the in-memory cache, or null.
  ItemReport? byId(int reportId) {
    for (final r in _reports) {
      if (r.id == reportId) return r;
    }
    return null;
  }

  /// Statistics for the profile screen.
  ({int total, int lost, int found, int resolved}) statsFor(int userId) {
    final mine = byUser(userId);
    return (
      total: mine.length,
      lost: mine.where((r) => r.status == ReportStatus.lost).length,
      found: mine.where((r) => r.status == ReportStatus.found).length,
      resolved: mine.where((r) => r.isResolved).length,
    );
  }

  /// Loads every report from the database.
  Future<void> loadAll() async {
    _reports = await _service.fetchAll();
    _loaded = true;
    notifyListeners();
  }

  /// Persists a new report (optionally with ownership questions and extra
  /// gallery photos) and refreshes the in-memory list.
  Future<void> addReport(
    ItemReport draft, {
    List<ClaimQuestion> questions = const [],
    List<String> extraImages = const [],
  }) async {
    final saved = await _service.insert(draft);
    if (questions.isNotEmpty) {
      await _service.saveQuestions(saved.id!, questions);
    }
    if (extraImages.isNotEmpty) {
      await ReportImageService().replaceAll(saved.id!, extraImages);
    }
    // Reload so related user information is refreshed.
    await loadAll();
  }

  /// Saves changes to an existing report (edit mode).
  Future<void> updateReport(
    ItemReport report, {
    List<ClaimQuestion>? questions,
  }) async {
    await _service.update(report.copyWith(updatedAt: DateTime.now()));
    if (questions != null) {
      await _service.saveQuestions(report.id!, questions);
    }
    await loadAll();
  }

  /// Moves a report to a new lifecycle state (claim workflow, mark returned).
  Future<void> setLifecycle(ItemReport report, ReportLifecycle lifecycle) =>
      updateReport(report.copyWith(lifecycle: lifecycle));

  /// Toggles between active and returned (author's "mark recovered").
  Future<void> toggleResolved(ItemReport report) => setLifecycle(
    report,
    report.isResolved ? ReportLifecycle.active : ReportLifecycle.returned,
  );

  /// Deletes a report the current user owns, plus its image file.
  Future<void> deleteReport(ItemReport report) async {
    await _service.delete(report.id!, report.userId);
    await _images.deleteImage(report.imagePath);
    _reports.removeWhere((r) => r.id == report.id);
    notifyListeners();
  }

  /// Deletes any report regardless of owner (admin moderation).
  Future<void> adminDeleteReport(ItemReport report) async {
    await _service.adminDelete(report.id!);
    await _images.deleteImage(report.imagePath);
    _reports.removeWhere((r) => r.id == report.id);
    notifyListeners();
  }

  /// Loads the ownership questions attached to a report.
  Future<List<ClaimQuestion>> questionsFor(int reportId) =>
      _service.fetchQuestions(reportId);

  /// Submits a claim attempt to the database.
  Future<void> submitClaim(Claim claim) => _service.submitClaim(claim);

  /// Fetches all claim attempts for [reportId] (owner/admin use).
  Future<List<Claim>> claimsFor(int reportId) => _service.fetchClaims(reportId);

  void setKeyword(String value) {
    _keyword = value;
    notifyListeners();
  }

  void setCategory(String? value) {
    _category = value;
    notifyListeners();
  }

  void setShowResolved(bool value) {
    _showResolved = value;
    notifyListeners();
  }

  /// Clears state on logout so the next user starts fresh.
  void reset() {
    _reports = [];
    _keyword = '';
    _category = null;
    _showResolved = false;
    _loaded = false;
    notifyListeners();
  }
}
