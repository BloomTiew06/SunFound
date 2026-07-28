import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/item_report.dart';

/// Aggregate campus lost-and-found statistics for the admin dashboard.
class AnalyticsOverview {
  final int totalReports;
  final int totalLost;
  final int totalFound;
  final int returned;
  final int activeUsers;
  final int openAbuseFlags;

  /// Fraction of reports that reached a returned/closed state (0–1).
  final double recoveryRate;

  /// Category → count, most common first.
  final List<MapEntry<String, int>> topCategories;

  /// Location → count, most common first.
  final List<MapEntry<String, int>> topLocations;

  /// Month label (e.g. "Jul") → count, chronological.
  final List<MapEntry<String, int>> monthlyReports;

  const AnalyticsOverview({
    required this.totalReports,
    required this.totalLost,
    required this.totalFound,
    required this.returned,
    required this.activeUsers,
    required this.openAbuseFlags,
    required this.recoveryRate,
    required this.topCategories,
    required this.topLocations,
    required this.monthlyReports,
  });
}

/// Computes dashboard statistics using Supabase queries.
class AnalyticsService {
  const AnalyticsService();

  SupabaseClient get _db => Supabase.instance.client;

  Future<AnalyticsOverview> overview() async {
    // Fetch all reports for aggregation.
    final allReports = await _db.from('reports').select('status, lifecycle, createdAt');

    final total = allReports.length;
    final lost = allReports.where((r) => r['status'] == 'lost').length;
    final found = allReports.where((r) => r['status'] == 'found').length;
    final returnedCount = allReports
        .where(
          (r) =>
              r['lifecycle'] == 'returned' || r['lifecycle'] == 'closed',
        )
        .length;

    // Count students.
    final users = await _db.from('users').select('id').eq('role', 'student');
    final activeUsers = users.length;

    // Count open abuse flags.
    final abuse = await _db
        .from('abuse_reports')
        .select('id')
        .eq('resolved', false);
    final openAbuseFlags = abuse.length;

    // Top categories.
    final categoryRows = await _db.from('reports').select('category');
    final categoryCount = <String, int>{};
    for (final r in categoryRows) {
      final k = r['category'] as String;
      categoryCount[k] = (categoryCount[k] ?? 0) + 1;
    }
    final topCategories = categoryCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topCats = topCategories.take(5).toList();

    // Top locations.
    final locationRows = await _db.from('reports').select('location');
    final locationCount = <String, int>{};
    for (final r in locationRows) {
      final k = r['location'] as String;
      locationCount[k] = (locationCount[k] ?? 0) + 1;
    }
    final topLocations = locationCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topLocs = topLocations.take(5).toList();

    // Monthly counts over the last six calendar months.
    final now = DateTime.now();
    const monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final monthly = <String, int>{};
    for (var i = 5; i >= 0; i--) {
      final m = DateTime(now.year, now.month - i);
      monthly['${monthNames[m.month - 1]} ${m.year % 100}'] = 0;
    }
    for (final row in allReports) {
      final dt = DateTime.tryParse(row['createdAt'] as String? ?? '');
      if (dt == null) continue;
      final key = '${monthNames[dt.month - 1]} ${dt.year % 100}';
      if (monthly.containsKey(key)) monthly[key] = monthly[key]! + 1;
    }

    return AnalyticsOverview(
      totalReports: total,
      totalLost: lost,
      totalFound: found,
      returned: returnedCount,
      activeUsers: activeUsers,
      openAbuseFlags: openAbuseFlags,
      recoveryRate: total == 0 ? 0 : returnedCount / total,
      topCategories: topCats,
      topLocations: topLocs,
      monthlyReports: monthly.entries.toList(),
    );
  }

  /// All reports for admin moderation, newest first.
  Future<List<ItemReport>> allReportsForModeration() async {
    final rows = await _db
        .from('reports')
        .select(
          'id, userId, title, description, category, status, lifecycle, '
          'itemDate, location, colour, building, imagePath, isResolved, '
          'createdAt, updatedAt, '
          'users!reports_userId_fkey(fullName, email)',
        )
        .order('createdAt', ascending: false);

    return rows.map((row) {
      final user = row['users'] as Map<String, dynamic>?;
      return ItemReport.fromSupabase({
        ...row,
        'reporterName': user?['fullName'] as String?,
        'reporterEmail': user?['email'] as String?,
      });
    }).toList();
  }
}
