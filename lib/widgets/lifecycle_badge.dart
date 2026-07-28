import 'package:flutter/material.dart';

import '../models/item_report.dart';
import '../theme/app_colors.dart';

/// Small chip showing a report's lifecycle state with a state-specific tint.
class LifecycleBadge extends StatelessWidget {
  final ReportLifecycle lifecycle;

  const LifecycleBadge({super.key, required this.lifecycle});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (lifecycle) {
      ReportLifecycle.active => (
        AppColors.availableSoft,
        AppColors.availableText,
      ),
      ReportLifecycle.pendingClaim => (
        AppColors.pendingSoft,
        AppColors.pendingText,
      ),
      ReportLifecycle.claimed => (AppColors.imageSurface, AppColors.primary),
      ReportLifecycle.returned => (AppColors.foundSoft, AppColors.foundText),
      ReportLifecycle.closed => (AppColors.claimedFill, AppColors.claimedText),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fg.withValues(alpha: 0.4)),
      ),
      child: Text(
        lifecycle.label,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
