
import 'package:flutter/material.dart';
import '../services/admin_service.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    future = AdminService.getUsers();
  }

  void refresh() {
    setState(() => future = AdminService.getUsers());
  }

  Future<bool> confirm(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Confirm'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> perform(Future<void> Function() action) async {
    try {
      await action();
      if (!mounted) return;
      refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Action completed successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FC),
      appBar: AppBar(
        title: const Text('User Management'),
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

          final users = snapshot.data ?? [];

          if (users.isEmpty) {
            return const Center(child: Text('No users found.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              final id = user['id'].toString();
              final role = user['role']?.toString() ?? 'student';

              return Card(
                color: Colors.white,
                child: ListTile(
                  leading: CircleAvatar(
                    child: Icon(
                      role == 'admin' ? Icons.admin_panel_settings : Icons.person,
                    ),
                  ),
                  title: Text(user['full_name']?.toString() ?? 'Unknown'),
                  subtitle: Text(
                    '${user['email'] ?? 'No email'}\n'
                    'Role: $role\n'
                    'Phone: ${user['phone'] ?? 'Not provided'}',
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (role == 'admin') {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Admin accounts cannot be managed here.'),
                          ),
                        );
                        return;
                      }

                      if (value == 'delete') {
                        final ok = await confirm(
                          'Permanently delete account?',
                          'This will permanently delete this user account. '
                          'The user will receive an email if email delivery is configured.',
                        );

                        if (ok) {
                          await perform(() => AdminService.deleteUser(id));
                        }
                      } else if (value == 'block' || value == 'unblock') {
                        final ok = await confirm(
                          value == 'block' ? 'Block user?' : 'Unblock user?',
                          'Are you sure you want to $value this account?',
                        );

                        if (ok) {
                          await perform(
                            () => value == 'block'
                                ? AdminService.blockUser(id)
                                : AdminService.unblockUser(id),
                          );
                        }
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'block',
                        child: Text('Block User'),
                      ),
                      PopupMenuItem(
                        value: 'unblock',
                        child: Text('Unblock User'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Permanently Delete'),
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
