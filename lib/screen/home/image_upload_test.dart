import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../widgets/item_image_picker.dart';
import '../../services/image_upload_service.dart';

class ImageUploadTestScreen extends StatefulWidget {
  const ImageUploadTestScreen({super.key});

  @override
  State<ImageUploadTestScreen> createState() => _ImageUploadTestScreenState();
}

class _ImageUploadTestScreenState extends State<ImageUploadTestScreen> {
  XFile? selectedImage;
  bool uploading = false;
  String? uploadedPath;
  String? imageUrl;

  Future<void> uploadImage() async {
    if (selectedImage == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Select an image first')));
      return;
    }

    setState(() => uploading = true);

    try {
      final path = await ImageUploadService.uploadImage(selectedImage!);

      final url = await ImageUploadService.getImageUrl(path);

      if (!mounted) return;

      setState(() {
        uploadedPath = path;
        imageUrl = url;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Image uploaded successfully!')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Upload failed: $e')));
    } finally {
      if (mounted) {
        setState(() => uploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Image Upload Test')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ItemImagePicker(
              onImageSelected: (image) {
                setState(() {
                  selectedImage = image;
                  uploadedPath = null;
                  imageUrl = null;
                });
              },
            ),

            const SizedBox(height: 25),

            ElevatedButton.icon(
              onPressed: uploading ? null : uploadImage,
              icon: const Icon(Icons.cloud_upload),
              label: Text(uploading ? 'Uploading...' : 'Upload to Supabase'),
            ),

            if (uploadedPath != null) ...[
              const SizedBox(height: 25),
              const Text(
                'Upload Successful!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 10),
              const Text('Storage path:'),
              SelectableText(uploadedPath!),
              const SizedBox(height: 15),
              if (imageUrl != null)
                Image.network(imageUrl!, height: 200, fit: BoxFit.contain),
            ],
          ],
        ),
      ),
    );
  }
}
