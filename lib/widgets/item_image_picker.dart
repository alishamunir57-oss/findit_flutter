import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/image_picker_service.dart';

class ItemImagePicker extends StatefulWidget {
  final Function(XFile) onImageSelected;

  const ItemImagePicker({super.key, required this.onImageSelected});

  @override
  State<ItemImagePicker> createState() => _ItemImagePickerState();
}

class _ItemImagePickerState extends State<ItemImagePicker> {
  XFile? selectedImage;
  bool loading = false;

  Future<void> pickImage(bool useCamera) async {
    setState(() => loading = true);

    try {
      final image = useCamera
          ? await ImagePickerService.pickFromCamera()
          : await ImagePickerService.pickFromGallery();

      if (!mounted) return;

      if (image != null) {
        setState(() {
          selectedImage = image;
        });

        widget.onImageSelected(image);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Image selection failed: $e')));
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 220,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: selectedImage == null
              ? const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.image_outlined, size: 55, color: Colors.grey),
                    SizedBox(height: 10),
                    Text('No image selected'),
                  ],
                )
              : FutureBuilder(
                  future: selectedImage!.readAsBytes(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    return ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.memory(snapshot.data!, fit: BoxFit.contain),
                    );
                  },
                ),
        ),

        const SizedBox(height: 18),

        if (loading)
          const CircularProgressIndicator()
        else
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => pickImage(true),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => pickImage(false),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery'),
                ),
              ),
            ],
          ),

        TextButton.icon(
          onPressed: () {
            setState(() => selectedImage = null);
          },
          icon: const Icon(Icons.delete_outline),
          label: const Text('Remove Image'),
        ),
      ],
    );
  }
}
