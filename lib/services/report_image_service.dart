import 'package:supabase_flutter/supabase_flutter.dart';

/// Stores extra photos attached to a report.
class ReportImageService {
  static const int maxExtraImages = 4;

  final SupabaseClient supabase;
  ReportImageService({SupabaseClient? client})
    : supabase = client ?? Supabase.instance.client;

  /// Replaces the extra images attached to a report.
  Future<void> replaceAll(int reportId, List<String> paths) async {
    await supabase.from('report_images').delete().eq('reportId', reportId);

    if (paths.isEmpty) return;

    final images = [
      for (var i = 0; i < paths.length && i < maxExtraImages; i++)
        {'reportId': reportId, 'path': paths[i], 'position': i},
    ];

    if (images.isNotEmpty) {
      await supabase.from('report_images').insert(images);
    }
  }

  /// Returns extra image paths in display order.
  Future<List<String>> pathsFor(int reportId) async {
    final data = await supabase
        .from('report_images')
        .select('path')
        .eq('reportId', reportId)
        .order('position');

    return (data as List).map((e) => e['path'] as String).toList();
  }

  /// Cover image first, then gallery images.
  Future<List<String>> galleryFor(int reportId, String? coverPath) async {
    final extras = await pathsFor(reportId);

    return [if (coverPath != null) coverPath, ...extras];
  }
}
