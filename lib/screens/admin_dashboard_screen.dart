
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/admin_service.dart';
import 'admin_users_screen.dart';
import 'admin_items_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_notifications_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState
    extends State<AdminDashboardScreen> {
  late Future<Map<String, int>> stats;

  @override
  void initState() {
    super.initState();
    stats = AdminService.getDashboardStats();
  }

  void refresh() {
    setState(() {
      stats = AdminService.getDashboardStats();
    });
  }

  Widget menuCard(
    BuildContext context,
    String title,
    IconData icon,
    Widget page,
    Color color,
  ) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => page),
          );
          if (mounted) refresh();
        },
      ),
    );
  }

  Widget statCard(
    BuildContext context,
    String title,
    int count,
    IconData icon,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: const Color(0xFF3157D5), size: 28),
            const SizedBox(height: 12),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: context.findItText,
              ),
            ),
            Text(
              title,
              style: TextStyle(color: context.findItTextSoft),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.findItBackground,
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: context.findItSurface,
        foregroundColor: context.findItText,
        actions: [
          IconButton(
            onPressed: refresh,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            onPressed: () async {
              await AdminService.client.auth.signOut();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => refresh(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Welcome, Admin! 👋',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: context.findItText,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Monitor and manage FindIT.',
              style: TextStyle(color: context.findItTextSoft),
            ),
            const SizedBox(height: 22),
            const Text(
              'Platform Statistics',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            FutureBuilder<Map<String, int>>(
              future: stats,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (snapshot.hasError) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text('Error: ${snapshot.error}'),
                          TextButton(
                            onPressed: refresh,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final s = snapshot.data!;

                final values = [
                  ('Total Users', s['users']!, Icons.people),
                  ('Total Items', s['items']!, Icons.inventory_2),
                  ('Lost Items', s['lost']!, Icons.search),
                  ('Found Items', s['found']!, Icons.check_circle_outline),
                  ('Active', s['active']!, Icons.pending_actions),
                  ('Claimed', s['claimed']!, Icons.assignment_turned_in),
                  ('Returned', s['returned']!, Icons.done_all),
                  ('Closed', s['closed']!, Icons.lock_outline),
                  ('Resolved', s['resolved']!, Icons.verified),
                  ('Complaints', s['complaints']!, Icons.report_problem),
                ];

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: values.length,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 1.5,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemBuilder: (_, index) {
                    final v = values[index];
                    return statCard(context, v.$1, v.$2, v.$3);
                  },
                );
              },
            ),
            const SizedBox(height: 24),
            const Text(
              'Management',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            menuCard(context, 'User Management', Icons.people,
                const AdminUsersScreen(), Colors.blue),
            menuCard(context, 'Lost & Found Management', Icons.inventory,
                const AdminItemsScreen(), Colors.green),
            menuCard(context, 'Complaint Management', Icons.report,
                const AdminReportsScreen(), Colors.orange),
            menuCard(context, 'Notifications & Announcements', Icons.notifications,
                const AdminNotificationsScreen(), Colors.purple),
          ],
        ),
      ),
    );
  }
}
