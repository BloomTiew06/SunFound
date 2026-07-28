import 'package:flutter/material.dart';

import '../models/item_report.dart';
import '../theme/app_colors.dart';

/// Dot-status pill from the Figma design: a coloured dot plus label on a
/// soft tint with a matching border (red "Lost", green "Found").
/// [label] overrides the default status text (e.g. "Posted by John Doe").
class StatusBadge extends StatelessWidget {
  final ReportStatus status;
  final bool isResolved;
  final String? label;

  /// When true the pill stretches and centres its content, as on the
  /// feed cards; otherwise it hugs the text.
  final bool expanded;

  const StatusBadge({
    super.key,
    required this.status,
    this.isResolved = false,
    this.label,
    this.expanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = isResolved
        ? (AppColors.claimedFill, AppColors.claimedText)
        : status == ReportStatus.lost
        ? (AppColors.lostSoft, AppColors.lostText)
        : (AppColors.foundSoft, AppColors.foundText);
    final text = label ?? (isResolved ? 'Resolved' : status.label);

    return Container(
      width: expanded ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.65)),
      ),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
