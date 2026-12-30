
import 'package:flutter/material.dart';

import '../models/item_model.dart';
import '../services/item_service.dart';
import '../services/image_upload_service.dart';
import '../theme/app_theme.dart';
import 'item_details_screen.dart';
import 'edit_report_screen.dart';

class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  late Future<List<ItemModel>> reportsFuture;

  String selectedType = 'All';
  bool processing = false;

  static const Color primaryColor = Color(0xFF3157D5);

  @override
  void initState() {
    super.initState();
    loadReports();
  }

  void loadReports() {
    reportsFuture = ItemService.getMyItems();
  }

  Future<void> refreshReports() async {
    setState(loadReports);
    await reportsFuture;
  }

  // EDIT REPORT
  Future<void> editReport(ItemModel item) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditReportScreen(item: item),
      ),
    );

    if (result == true && mounted) {
      setState(loadReports);
    }
  }

  // DELETE REPORT
  Future<void> deleteReport(ItemModel item) async {
    if (item.id == null || processing) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Report?'),
        content: Text(
          'Are you sure you want to delete "${item.title}"? '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => processing = true);

    try {
      await ItemService.deleteItem(item.id!);

      if (item.imageUrl != null &&
          item.imageUrl!.isNotEmpty) {
        try {
          await ImageUploadService.deleteImage(
            item.imageUrl!,
          );
        } catch (e) {
          debugPrint('Image cleanup failed: $e');
        }
      }

      if (!mounted) return;

      setState(loadReports);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Report deleted successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => processing = false);
      }
    }
  }

  // MARK AS RESOLVED
  Future<void> resolveReport(ItemModel item) async {
    if (item.id == null || processing) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mark as Resolved?'),
        content: const Text(
          'Has this lost/found item been successfully returned? '
          'The report status will change to RETURNED.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => processing = true);

    try {
      await ItemService.resolveItem(item.id!);

      if (!mounted) return;

      setState(loadReports);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Report marked as returned!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => processing = false);
      }
    }
  }

  // STATUS LABEL
  String statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return 'ACTIVE';
      case 'claimed':
        return 'CLAIMED';
      case 'returned':
        return 'RETURNED';
      case 'closed':
        return 'CLOSED';
      default:
        return status.toUpperCase();
    }
  }

  Color statusColor(String status, BuildContext context) {
    switch (status.toLowerCase()) {
      case 'active':
        return Colors.blue;
      case 'claimed':
        return Colors.orange;
      case 'returned':
        return Colors.green;
      case 'closed':
        return context.findItTextSoft;
      default:
        return context.findItText;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.findItBackground,

      appBar: AppBar(
        title: const Text(
          'My Reports',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: context.findItSurface,
        foregroundColor: context.findItAccent,
        actions: [
          IconButton(
            onPressed: processing ? null : refreshReports,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: Column(
        children: [
          // FILTERS
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: ['All', 'Lost', 'Found'].map((type) {
                final selected = selectedType == type;

                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ChoiceChip(
                    label: Text(type),
                    selected: selected,
                    selectedColor: context.findItAccent,
                    labelStyle: TextStyle(
                      color:
                          selected ? Colors.white : context.findItTextSoft,
                    ),
                    onSelected: (_) {
                      setState(() => selectedType = type);
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          // REPORTS
          Expanded(
            child: FutureBuilder<List<ItemModel>>(
              future: reportsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 50,
                            color: Colors.red,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Unable to load reports.',
                            style: TextStyle(color: context.findItText),
                          ),
                          const SizedBox(height: 10),
                          Text('${snapshot.error}'),
                          ElevatedButton(
                            onPressed: () {
                              setState(loadReports);
                            },
                            child: const Text('Try Again'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final allReports = snapshot.data ?? [];

                final reports = allReports.where((item) {
                  return selectedType == 'All' ||
                      item.type.toLowerCase() ==
                          selectedType.toLowerCase();
                }).toList();

                if (reports.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: refreshReports,
                    child: ListView(
                      physics:
                          const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(height: 120),
                        Icon(
                          Icons.assignment_outlined,
                          size: 65,
                          color: context.findItTextSoft,
                        ),
                        SizedBox(height: 15),
                        Center(
                          child: Text(
                            'You have no reports yet.',
                            style: TextStyle(
                              fontSize: 16,
                              color: context.findItText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: refreshReports,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    itemCount: reports.length,
                    itemBuilder: (context, index) {
                      return _buildReportCard(reports[index]);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // REPORT CARD
  Widget _buildReportCard(ItemModel item) {
    final status = item.status.toLowerCase();
    final isActive = status == 'active';
    final canResolve =
        status == 'active' || status == 'claimed';

    return Card(
      color: context.findItSurface,
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),

      child: ListTile(
        contentPadding: const EdgeInsets.all(12),

        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ItemDetailsScreen(item: item),
            ),
          );
        },

        leading: SizedBox(
          width: 65,
          height: 65,
          child: item.imageUrl == null ||
                  item.imageUrl!.isEmpty
              ? const Icon(Icons.image_outlined)
              : FutureBuilder<String>(
                  future: ImageUploadService.getImageUrl(
                    item.imageUrl!,
                  ),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Icon(Icons.image_outlined);
                    }

                    return Image.network(
                      snapshot.data!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.broken_image),
                    );
                  },
                ),
        ),

        title: Text(
          item.title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${item.category} • ${item.location}',
              maxLines: 2,
            ),
            const SizedBox(height: 5),
            Text(
              statusLabel(item.status),
              style: TextStyle(
                color: statusColor(item.status, context),
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ],
        ),

        trailing: processing
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
            : PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    editReport(item);
                  } else if (value == 'delete') {
                    deleteReport(item);
                  } else if (value == 'resolve') {
                    resolveReport(item);
                  }
                },

                itemBuilder: (context) => [
                  if (isActive)
                    const PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        leading: Icon(Icons.edit_outlined),
                        title: Text('Edit Report'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),

                  if (canResolve)
                    const PopupMenuItem(
                      value: 'resolve',
                      child: ListTile(
                        leading: Icon(
                          Icons.check_circle_outline,
                          color: Colors.green,
                        ),
                        title: Text('Mark as Resolved'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),

                  const PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                      ),
                      title: Text('Delete Report'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
