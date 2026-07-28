import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Renders a report image from any supported path:
/// - `asset:assets/...` → bundled sample image ([Image.asset])
/// - `http://` or `https://` → Supabase Storage URL ([Image.network])
/// - a file path → user photo ([Image.file], mobile only)
/// - null / unknown → soft lavender placeholder
///
/// One place decides how a report image is drawn, so every card, tile and
/// gallery stays consistent.
class ReportImage extends StatelessWidget {
  final String? path;
  final BoxFit fit;
  final double iconSize;

  const ReportImage({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
    this.iconSize = 34,
  });

  static const String assetPrefix = 'asset:';

  static bool isAsset(String? path) =>
      path != null && path.startsWith(assetPrefix);

  static bool isNetwork(String? path) =>
      path != null &&
      (path.startsWith('http://') || path.startsWith('https://'));

  @override
  Widget build(BuildContext context) {
    final p = path;
    if (p != null && isAsset(p)) {
      return Image.asset(
        p.substring(assetPrefix.length),
        fit: fit,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }
    if (p != null && isNetwork(p)) {
      return Image.network(
        p,
        fit: fit,
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return Container(
            color: AppColors.imageSurface,
            alignment: Alignment.center,
            child: const CircularProgressIndicator(strokeWidth: 2),
          );
        },
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }
    // File images are unavailable in the browser.
    if (p != null && !kIsWeb) {
      return Image.file(
        File(p),
        fit: fit,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() => Container(
    color: AppColors.imageSurface,
    alignment: Alignment.center,
    child: Icon(
      Icons.image_outlined,
      color: const Color(0xFFB8C6E4),
      size: iconSize,
    ),
  );
}
