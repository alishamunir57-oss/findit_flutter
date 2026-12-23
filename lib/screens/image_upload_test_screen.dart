import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../widgets/item_image_picker.dart';
import '../services/image_upload_service.dart';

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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an image first.')),
      );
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
      appBar: AppBar(title: const Text('Test Image Upload')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Upload Item Photograph',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            const Text('Select an image using your camera or gallery.'),

            const SizedBox(height: 25),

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

            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: uploading ? null : uploadImage,
                icon: const Icon(Icons.cloud_upload),
                label: Text(uploading ? 'Uploading...' : 'Upload to Supabase'),
              ),
            ),

            if (uploadedPath != null) ...[
              const SizedBox(height: 25),

              const Text(
                'Upload Successful!',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),

              const SizedBox(height: 8),

              SelectableText(uploadedPath!),
            ],

            if (imageUrl != null) ...[
              const SizedBox(height: 20),

              const Text('Uploaded Image Preview'),

              const SizedBox(height: 10),

              Image.network(
                imageUrl!,
                height: 220,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Text('Unable to load uploaded image.');
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
