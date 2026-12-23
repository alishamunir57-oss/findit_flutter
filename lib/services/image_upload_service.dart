import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

class ImageUploadService {
  static final SupabaseClient _client = Supabase.instance.client;

  static const String bucketName = 'item-images';

  static Future<String> uploadImage(XFile image) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please login before uploading an image.');
    }

    final bytes = await image.readAsBytes();

    if (bytes.isEmpty) {
      throw Exception('Selected image is empty.');
    }

    // Create a unique image filename.
    final extension = image.name.contains('.')
        ? image.name.split('.').last.toLowerCase()
        : 'jpg';

    const allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];

    if (!allowedExtensions.contains(extension)) {
      throw Exception('Unsupported image format.');
    }

    if (bytes.length > 5 * 1024 * 1024) {
      throw Exception('Image must be smaller than 5 MB.');
    }

    final fileName = '${DateTime.now().microsecondsSinceEpoch}.$extension';

    // Each user gets their own storage folder.
    final filePath = '${user.id}/$fileName';

    await _client.storage
        .from(bucketName)
        .uploadBinary(
          filePath,
          bytes,
          fileOptions: FileOptions(
            contentType: image.mimeType ?? 'image/jpeg',
            upsert: false,
          ),
        );

    return filePath;
  }

  static Future<String> getImageUrl(String filePath) async {
    return await _client.storage
        .from(bucketName)
        .createSignedUrl(filePath, 3600);
  }

  static Future<void> deleteImage(String filePath) async {
    await _client.storage.from(bucketName).remove([filePath]);
  }
}
