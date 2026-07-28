import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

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
