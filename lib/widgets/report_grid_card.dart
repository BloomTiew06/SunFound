import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/item_report.dart';
import '../theme/app_colors.dart';
import 'status_badge.dart';

import 'report_image.dart';

/// Feed grid tile matching the Figma design: lavender image area, bold
/// title, location line, grey date, then a full-width dot-status pill.
class ReportGridCard extends StatelessWidget {
  final ItemReport report;
  final VoidCallback onTap;

  const ReportGridCard({super.key, required this.report, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1.5,
              child: Hero(
                tag: 'report-image-${report.id}',
                child: ReportImage(path: report.imagePath, iconSize: 36),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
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
                      report.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('MMMM d, yyyy').format(report.itemDate),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textGrey,
                      ),
                    ),
                    const Spacer(),
                    StatusBadge(
                      status: report.status,
                      isResolved: report.isResolved,
                      expanded: true,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
