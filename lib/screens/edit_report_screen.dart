
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/item_model.dart';
import '../services/item_service.dart';
import '../services/image_upload_service.dart';
import '../theme/app_theme.dart';
import '../widgets/item_image_picker.dart';

class EditReportScreen extends StatefulWidget {
  final ItemModel item;

  const EditReportScreen({
    super.key,
    required this.item,
  });

  @override
  State<EditReportScreen> createState() =>
      _EditReportScreenState();
}

class _EditReportScreenState extends State<EditReportScreen> {
  late TextEditingController titleController;
  late TextEditingController locationController;
  late TextEditingController descriptionController;

  late String category;
  late DateTime itemDate;

  XFile? selectedImage;

  bool saving = false;

  final List<String> categories = [
    'Electronics',
    'Bags',
    'Documents',
    'Accessories',
    'Clothing',
    'Keys',
    'Other',
  ];

  @override
  void initState() {
    super.initState();

    titleController =
        TextEditingController(text: widget.item.title);

    locationController =
        TextEditingController(text: widget.item.location);

    descriptionController =
        TextEditingController(text: widget.item.description);

    category = widget.item.category;
    itemDate = widget.item.itemDate;
  }

  Future<void> chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: itemDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (date != null && mounted) {
      setState(() => itemDate = date);
    }
  }

  Future<void> saveChanges() async {
    if (titleController.text.trim().isEmpty ||
        locationController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Title and location are required.'),
        ),
      );
      return;
    }

    setState(() => saving = true);

    try {
      String? imagePath = widget.item.imageUrl;

      // Upload new image only if user selected one.
      if (selectedImage != null) {
        imagePath =
            await ImageUploadService.uploadImage(selectedImage!);
      }

      final updatedItem = ItemModel(
        id: widget.item.id,
        userId: widget.item.userId,
        title: titleController.text.trim(),
        category: category,
        type: widget.item.type,
        imageUrl: imagePath,
        location: locationController.text.trim(),
        description: descriptionController.text.trim(),
        itemDate: itemDate,
        status: widget.item.status,
        createdAt: widget.item.createdAt,
      );

      await ItemService.updateItem(updatedItem);

      // Delete old image only after successful database update.
      if (selectedImage != null &&
          widget.item.imageUrl != null &&
          widget.item.imageUrl!.isNotEmpty &&
          widget.item.imageUrl != imagePath) {
        try {
          await ImageUploadService.deleteImage(
            widget.item.imageUrl!,
          );
        } catch (e) {
          debugPrint('Old image cleanup failed: $e');
        }
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Report updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Update failed: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    locationController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.findItBackground,

      appBar: AppBar(
        title: const Text('Edit My Report'),
        backgroundColor: context.findItSurface,
        foregroundColor: context.findItAccent,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Update Item Information',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: context.findItText,
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Current Photograph',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            if (widget.item.imageUrl != null &&
                widget.item.imageUrl!.isNotEmpty)
              FutureBuilder<String>(
                future: ImageUploadService.getImageUrl(
                  widget.item.imageUrl!,
                ),
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const SizedBox(
                      height: 150,
                      child: Center(
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  if (snapshot.hasError || !snapshot.hasData) {
                    return const Icon(
                      Icons.broken_image,
                      size: 70,
                    );
                  }

                  return ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(
                      snapshot.data!,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  );
                },
              ),

            const SizedBox(height: 15),

            const Text(
              'Select New Photograph (Optional)',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            ItemImagePicker(
              onImageSelected: (image) {
                setState(() {
                  selectedImage = image;
                });
              },
            ),

            const SizedBox(height: 20),

            const Text(
              'Item Name',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                filled: true,
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Category',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            DropdownButtonFormField<String>(
              initialValue: categories.contains(category)
                  ? category
                  : null,
              decoration: const InputDecoration(
                filled: true,
                border: OutlineInputBorder(),
              ),
              hint: const Text('Select category'),
              items: categories.map((value) {
                return DropdownMenuItem(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: saving
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => category = value);
                      }
                    },
            ),

            const SizedBox(height: 20),

            const Text(
              'Location',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: locationController,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.location_on_outlined),
                filled: true,
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Date',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            OutlinedButton.icon(
              onPressed: saving ? null : chooseDate,
              icon: const Icon(Icons.calendar_month),
              label: Text(
                '${itemDate.day}/${itemDate.month}/${itemDate.year}',
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Description',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: descriptionController,
              maxLines: 4,
              decoration: const InputDecoration(
                filled: true,
                border: OutlineInputBorder(),
                hintText: 'Additional information...',
              ),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: saving ? null : saveChanges,
                icon: saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  saving ? 'Saving...' : 'Save Changes',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.findItAccent,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
