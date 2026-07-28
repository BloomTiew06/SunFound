import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/item_report.dart';
import '../providers/auth_provider.dart';
import '../providers/report_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/avatar_button.dart';
import '../widgets/empty_state.dart';
import '../widgets/segmented_pill.dart';
import '../widgets/report_image.dart';
import '../widgets/status_badge.dart';

/// The logged-in user's own reports (FR-13), matching the Figma
/// "My Reports" frames: All/Lost/Found segmented pill and list rows with
/// a thumbnail, title, date, status pill and an availability chip.
/// Tapping a row opens the Edit Report screen (FR-11/12/15); ownership
/// is enforced in the service layer (FR-14).
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  int _filterIndex = 0; // 0 = All, 1 = Lost, 2 = Found

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final reports = context.watch<ReportProvider>();
    var mine = user == null ? <ItemReport>[] : reports.byUser(user.id!);
    if (_filterIndex == 1) {
      mine = mine.where((r) => r.status == ReportStatus.lost).toList();
    } else if (_filterIndex == 2) {
      mine = mine.where((r) => r.status == ReportStatus.found).toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Reports'),
        actions: const [AvatarButton()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SegmentedPill(
              labels: const ['All', 'Lost', 'Found'],
              selectedIndex: _filterIndex,
              onChanged: (i) => setState(() => _filterIndex = i),
            ),
          ),
          Expanded(
            child: mine.isEmpty
                ? const EmptyState(
                    icon: Icons.folder_open_outlined,
                    title: 'No reports yet',
                    message:
                        'Reports you submit will appear here, where you '
                        'can edit, resolve or delete them.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    itemCount: mine.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => _MyReportRow(
                      report: mine[i],
                      onTap: () => Navigator.pushNamed(
                        context,
                        '/edit-report',
                        arguments: mine[i],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// One My Reports row: lavender thumb, title, date, status pill on the
/// left; availability chip on the right, per the design.
class _MyReportRow extends StatelessWidget {
  final ItemReport report;
  final VoidCallback onTap;

  const _MyReportRow({required this.report, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.imageSurface,
              borderRadius: BorderRadius.circular(16),
            ),
            clipBehavior: Clip.antiAlias,
            child: _thumb(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  report.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  DateFormat('MMMM d, yyyy').format(report.itemDate),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textGrey,
                  ),
                ),
                const SizedBox(height: 6),
                StatusBadge(status: report.status),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const SizedBox(height: 20),
              _AvailabilityChip(isResolved: report.isResolved),
            ],
          ),
        ],
      ),
    );
  }

  Widget _thumb() => ReportImage(path: report.imagePath, iconSize: 26);
}

/// Right-aligned availability chip: soft blue "Available" while active,
/// grey "Resolved" once the item is recovered.
class _AvailabilityChip extends StatelessWidget {
  final bool isResolved;

  const _AvailabilityChip({required this.isResolved});

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = isResolved
        ? (AppColors.claimedFill, AppColors.claimedText, 'Resolved')
        : (AppColors.availableSoft, AppColors.availableText, 'Available');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fg.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
