import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/claim.dart';
import '../models/item_report.dart';
import '../providers/auth_provider.dart';
import '../providers/report_provider.dart';
import '../services/report_image_service.dart';
import '../theme/app_colors.dart';
import '../widgets/report_image.dart';
import '../widgets/status_badge.dart';
import 'image_gallery_screen.dart';

/// Full item details (FR-08), matching the Figma detail frames: a pale
/// blue hero with the photo on a white rounded card and an X close
/// button, then title, location/time lines, description, the reporter
/// pill and a full-width blue call-to-action.
class ItemDetailScreen extends StatefulWidget {
  final ItemReport report;

  const ItemDetailScreen({super.key, required this.report});

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  /// Cover photo plus any extra gallery photos.
  List<String> _gallery = const [];
  List<Claim>? _claims;
  bool _claimsLoading = false;

  ItemReport get report => widget.report;

  @override
  void initState() {
    super.initState();
    _loadGallery();
  }

  Future<void> _loadGallery() async {
    final paths = await ReportImageService().galleryFor(
      report.id!,
      report.imagePath,
    );
    if (!mounted) return;
    setState(() => _gallery = paths);
  }

  Future<void> _loadClaims() async {
    if (_claimsLoading) return;
    setState(() => _claimsLoading = true);
    try {
      final claims = await context.read<ReportProvider>().claimsFor(report.id!);
      if (!mounted) return;
      setState(() {
        _claims = claims;
        _claimsLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _claimsLoading = false);
    }
  }

  void _openGallery(int index) {
    if (_gallery.isEmpty) return;
    Navigator.pushNamed(
      context,
      '/gallery',
      arguments: GalleryArgs(
        paths: _gallery,
        initialIndex: index,
        title: report.title,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<AuthProvider>().user;
    final isOwner = currentUser?.id == report.userId;
    final isAdmin = currentUser?.isAdmin ?? false;
    final canSeeClaims = isOwner || isAdmin;
    final isFound = report.status == ReportStatus.found;
    final authorLabel = isFound
        ? 'Found By ${report.reporterName ?? "Unknown"}'
        : 'Posted by ${report.reporterName ?? "Unknown"}';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero header: pale blue backdrop, X close, white image card.
            Container(
              width: double.infinity,
              color: AppColors.heroSurface,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: AppColors.textDark,
                      size: 26,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.pop(context),
                  ),
                  Center(
                    child: GestureDetector(
                      onTap: () => _openGallery(0),
                      child: Hero(
                        tag: 'report-image-${report.id}',
                        child: Container(
                          width: 240,
                          height: 220,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ReportImage(
                            path: report.imagePath,
                            iconSize: 56,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Thumbnails for the remaining photos (up to 5 total).
                  if (_gallery.length > 1) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 56,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _gallery.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, i) => GestureDetector(
                          onTap: () => _openGallery(i),
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: ReportImage(path: _gallery[i], iconSize: 20),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                children: [
                  Text(
                    report.title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Location: ${report.location}',
                    style: const TextStyle(fontSize: 14),
                  ),
                  Text(
                    'Time: ${DateFormat('MMMM d, yyyy').format(report.itemDate)}',
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Description',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    report.description,
                    style: const TextStyle(
                      color: AppColors.textGrey,
                      height: 1.45,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: StatusBadge(
                      status: report.status,
                      isResolved: report.isResolved,
                      label: authorLabel,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Category: ${report.category}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textGrey,
                    ),
                  ),
                  // Claims section — visible to owner and admins only.
                  if (canSeeClaims) ...[
                    const SizedBox(height: 24),
                    _ClaimsSection(
                      claims: _claims,
                      isLoading: _claimsLoading,
                      onLoad: _loadClaims,
                    ),
                  ],
                ],
              ),
            ),
            if (!isOwner && !report.isResolved)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                child: _CtaButton(report: report, isFound: isFound),
              ),
          ],
        ),
      ),
    );
  }
}

/// "+ I'm looking for this item" (found reports → claim quiz when
/// ownership questions exist) or "+ I Have This Item" (lost reports →
/// reveal the owner's contact so the finder can return it).
class _CtaButton extends StatelessWidget {
  final ItemReport report;
  final bool isFound;

  const _CtaButton({required this.report, required this.isFound});

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      icon: const Icon(Icons.add, size: 20),
      label: Text(isFound ? "I'm looking for this item" : 'I Have This Item'),
      onPressed: () async {
        if (!isFound) {
          _showContact(
            context,
            title: 'Return this item',
            message:
                'Contact ${report.reporterName ?? "the owner"} to return '
                'the item:\n\n${report.reporterEmail ?? "(e-mail unavailable)"}',
          );
          return;
        }
        final questions = await context.read<ReportProvider>().questionsFor(
          report.id!,
        );
        if (!context.mounted) return;
        if (questions.isEmpty) {
          _showContact(
            context,
            title: 'Claim this item',
            message:
                'The finder has not set ownership questions. Please '
                'approach the campus security office and quote report '
                '#${report.id}.',
          );
        } else {
          Navigator.pushNamed(context, '/claim-quiz', arguments: report);
        }
      },
    );
  }

  void _showContact(
    BuildContext context, {
    required String title,
    required String message,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}

/// Collapsible claims section shown only to the report owner / admins.
///
/// On first display it shows a "View Claim Attempts" button; tapping it fires
/// [onLoad] which fills [claims] from Supabase.
class _ClaimsSection extends StatelessWidget {
  final List<Claim>? claims;
  final bool isLoading;
  final VoidCallback onLoad;

  const _ClaimsSection({
    required this.claims,
    required this.isLoading,
    required this.onLoad,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Claim Attempts',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            if (claims == null && !isLoading)
              TextButton(onPressed: onLoad, child: const Text('Load'))
            else if (isLoading)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              IconButton(
                icon: const Icon(Icons.refresh, size: 18),
                onPressed: onLoad,
                tooltip: 'Refresh',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
          ],
        ),
        if (claims != null) ...[
          if (claims!.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No claim attempts yet.',
                style: TextStyle(color: AppColors.textGrey, fontSize: 13),
              ),
            )
          else
            for (final claim in claims!)
              _ClaimRow(claim: claim),
        ],
      ],
    );
  }
}

class _ClaimRow extends StatelessWidget {
  final Claim claim;
  const _ClaimRow({required this.claim});

  @override
  Widget build(BuildContext context) {
    final passed = claim.passed;
    final color = passed ? AppColors.success : AppColors.danger;
    final label = passed ? 'PASS' : 'FAIL';
    final dt = DateFormat('d MMM yyyy, HH:mm').format(claim.createdAt.toLocal());

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  claim.claimantName ?? 'User #${claim.claimantId}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
                Text(
                  dt,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textGrey,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withValues(alpha: 0.4)),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
