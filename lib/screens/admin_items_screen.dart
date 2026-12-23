
import 'package:flutter/material.dart';
import '../services/admin_service.dart';

class AdminItemsScreen extends StatefulWidget {
  const AdminItemsScreen({super.key});

  @override
  State<AdminItemsScreen> createState() => _AdminItemsScreenState();
}

class _AdminItemsScreenState extends State<AdminItemsScreen> {
  late Future<List<Map<String, dynamic>>> future;

  final statuses = [
    'active',
    'claimed',
    'returned',
    'closed',
    'resolved',
  ];

  @override
  void initState() {
    super.initState();
    future = AdminService.getItems();
  }

  void refresh() {
    setState(() => future = AdminService.getItems());
  }

  Future<void> updateStatus(String id, String status) async {
    try {
      await AdminService.updateItemStatus(id, status);
      if (!mounted) return;
      refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Item status updated.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> deleteItem(Map<String, dynamic> item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Item?'),
        content: const Text(
          'This will permanently delete this item report. The owner will be notified.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await AdminService.deleteItem(
        item['id'].toString(),
        item['user_id'].toString(),
        item['title']?.toString() ?? 'item',
      );
      if (!mounted) return;
      refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Item deleted successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FC),
      appBar: AppBar(
        title: const Text('Lost & Found Management'),
        actions: [
          IconButton(onPressed: refresh, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final items = snapshot.data ?? [];

          if (items.isEmpty) {
            return const Center(child: Text('No items found.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final status = item['status']?.toString() ?? 'active';

              return Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['title']?.toString() ?? 'Untitled',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text('Type: ${item['type'] ?? '-'}'),
                      Text('Category: ${item['category'] ?? '-'}'),
                      Text('Location: ${item['location'] ?? '-'}'),
                      Text('Owner ID: ${item['user_id'] ?? '-'}'),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: statuses.contains(status)
                                  ? status
                                  : 'active',
                              decoration: const InputDecoration(
                                labelText: 'Item Status',
                                border: OutlineInputBorder(),
                              ),
                              items: statuses.map((s) {
                                return DropdownMenuItem(
                                  value: s,
                                  child: Text(s.toUpperCase()),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  updateStatus(
                                    item['id'].toString(),
                                    value,
                                  );
                                }
                              },
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete item',
                            color: Colors.red,
                            onPressed: () => deleteItem(item),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
