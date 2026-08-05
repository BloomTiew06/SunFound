import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/item_report.dart';
import '../../providers/report_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/lifecycle_badge.dart';
import '../../widgets/report_image.dart';
import '../../widgets/status_badge.dart';
import '../item_detail_screen.dart';

/// Admin moderation: every report (any lifecycle, any owner) with a delete
/// action for inappropriate or duplicate content.
class AdminModerationScreen extends StatelessWidget {
  const AdminModerationScreen({super.key});

  Future<void> _confirmDelete(BuildContext context, ItemReport report) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete report?'),
        content: Text(
          '"${report.title}" by ${report.reporterName ?? "unknown"} will be '
          'permanently removed. This cannot be undone.',
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await context.read<ReportProvider>().adminDeleteReport(report);
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Report deleted')));
  }

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<ReportProvider>().allReports;
    return Scaffold(
      appBar: AppBar(title: const Text('Moderation')),
      body: reports.isEmpty
          ? const Center(
              child: Text(
                'No reports to moderate',
                style: TextStyle(color: AppColors.textGrey),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: reports.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final r = reports[i];
                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ItemDetailScreen(report: r),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.cardSoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 56,
                            height: 56,
                            child: ReportImage(path: r.imagePath, iconSize: 22),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'by ${r.reporterName ?? "unknown"} · '
                                '${DateFormat('d MMM').format(r.createdAt)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textGrey,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  StatusBadge(status: r.status),
                                  LifecycleBadge(lifecycle: r.lifecycle),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.danger,
                          ),
                          onPressed: () => _confirmDelete(context, r),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
