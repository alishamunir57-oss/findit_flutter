
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/item_model.dart';
import '../services/item_service.dart';
import '../services/image_upload_service.dart';
import '../services/match_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/item_image_picker.dart';

class ReportItemScreen extends StatefulWidget {
  final String itemType;

  const ReportItemScreen({
    super.key,
    required this.itemType,
  });

  @override
  State<ReportItemScreen> createState() =>
      _ReportItemScreenState();
}

class _ReportItemScreenState extends State<ReportItemScreen> {
  final titleController = TextEditingController();
  final locationController = TextEditingController();
  final descriptionController = TextEditingController();

  XFile? selectedImage;
  String? category;
  DateTime itemDate = DateTime.now();

  bool submitting = false;

  final categories = [
    'Electronics',
    'Bags',
    'Documents',
    'Accessories',
    'Clothing',
    'Keys',
    'Other',
  ];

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

  Future<void> submitReport() async {
    if (titleController.text.trim().isEmpty ||
        locationController.text.trim().isEmpty ||
        category == null ||
        selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please complete all required fields and select an image.',
          ),
        ),
      );
      return;
    }

    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login first.'),
        ),
      );
      return;
    }

    setState(() => submitting = true);

    String? uploadedPath;
    bool reportSaved = false;

    try {
      // 1. Upload image.
      uploadedPath =
          await ImageUploadService.uploadImage(selectedImage!);

      // 2. Create item model.
      final item = ItemModel(
        userId: user.id,
        title: titleController.text.trim(),
        category: category!,
        type: widget.itemType,
        imageUrl: uploadedPath,
        location: locationController.text.trim(),
        description: descriptionController.text.trim(),
        itemDate: itemDate,
      );

      // 3. Save item and receive database ID.
      final itemId = await ItemService.createItem(item);

      reportSaved = true;

      // 4. Automatically find matching items.
      try {
        final matches = await MatchService.findMatches(item);

        // 5. Notify owners of matching reports.
        await NotificationService.createMatchNotifications(
          newItem: item,
          newItemId: itemId,
          matches: matches,
        );
      } catch (matchError) {
        // Matching failure should not undo a successful report.
        debugPrint(
          'Automatic matching failed: $matchError',
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Report submitted successfully!',
          ),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      // Delete uploaded image only if report was not saved.
      if (uploadedPath != null && !reportSaved) {
        try {
          await ImageUploadService.deleteImage(uploadedPath);
        } catch (_) {
          // Preserve original error.
        }
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Submission failed: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => submitting = false);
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
    final isLost = widget.itemType.toLowerCase() == 'lost';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isLost ? 'Report Lost Item' : 'Report Found Item',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isLost
                  ? 'What did you lose?'
                  : 'What did you find?',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Upload a photograph and provide item information.',
              style: TextStyle(color: context.findItTextSoft),
            ),

            const SizedBox(height: 25),

            const Text(
              'Item Photograph *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            ItemImagePicker(
              onImageSelected: (image) {
                setState(() => selectedImage = image);
              },
            ),

            const SizedBox(height: 25),

            const Text(
              'Item Name *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                hintText: 'e.g. Mobile Phone, Wallet',
                filled: true,
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Category *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            DropdownButtonFormField<String>(
              initialValue: category,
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
              onChanged: submitting
                  ? null
                  : (value) {
                      setState(() => category = value);
                    },
            ),

            const SizedBox(height: 20),

            const Text(
              'Location *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: locationController,
              decoration: const InputDecoration(
                hintText: 'Where was it lost/found?',
                prefixIcon: Icon(Icons.location_on_outlined),
                filled: true,
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Date *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            OutlinedButton.icon(
              onPressed: submitting ? null : chooseDate,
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
                hintText: 'Additional information...',
                filled: true,
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: submitting ? null : submitReport,
                icon: submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.cloud_upload_outlined),
                label: Text(
                  submitting
                      ? 'Submitting...'
                      : 'Submit Report',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.findItAccent,
                  foregroundColor: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }
}
