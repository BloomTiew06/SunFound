import 'dart:math';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Uploads and deletes report photos in Supabase Storage.
///
/// Both Android/iOS and Flutter Web are supported through a single code
/// path: [XFile.readAsBytes] works on every platform (including `blob:`
/// URLs on web), so this service never touches `dart:io` or `File()`.
class ImageStorageService {
  final SupabaseClient supabase;

  ImageStorageService({SupabaseClient? client})
      : supabase = client ?? Supabase.instance.client;

  static const bucket = 'lost_items';

  static const Map<String, String> _contentTypes = {
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
    '.png': 'image/png',
    '.webp': 'image/webp',
    '.gif': 'image/gif',
    '.heic': 'image/heic',
    '.heif': 'image/heif',
  };

  /// Reads [image]'s bytes and uploads them to the `reports/` folder in
  /// [bucket], returning the public URL to store on the report.
  Future<String> uploadImage(XFile image) async {
    final extension = _extensionOf(image);
    final fileName =
        '${DateTime.now().microsecondsSinceEpoch}_${_randomSuffix()}$extension';
    final storagePath = 'reports/$fileName';

    final Uint8List bytes = await image.readAsBytes();

    await supabase.storage.from(bucket).uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            upsert: true,
            contentType: _contentTypes[extension] ?? 'image/jpeg',
          ),
        );

    return supabase.storage.from(bucket).getPublicUrl(storagePath);
  }

  /// Deletes the storage object behind a public URL previously returned by
  /// [uploadImage]. Paths that aren't Storage URLs (bundled `asset:` samples,
  /// or already-null paths) are ignored.
  Future<void> deleteImage(String? publicUrl) async {
    if (publicUrl == null) return;
    if (!publicUrl.startsWith('http://') && !publicUrl.startsWith('https://')) {
      return;
    }

    final uri = Uri.parse(publicUrl);
    final segments = uri.pathSegments;
    final index = segments.indexOf(bucket);
    if (index == -1) return;

    final storagePath = segments.sublist(index + 1).join('/');
    await supabase.storage.from(bucket).remove([storagePath]);
  }

  String _extensionOf(XFile image) {
    final fromName = p.extension(image.name);
    if (fromName.isNotEmpty) return fromName.toLowerCase();

    final mime = image.mimeType;
    if (mime != null && mime.contains('/')) {
      return '.${mime.split('/').last}';
    }
    return '.jpg';
  }

  String _randomSuffix() => Random().nextInt(0x7fffffff).toRadixString(16);
}
