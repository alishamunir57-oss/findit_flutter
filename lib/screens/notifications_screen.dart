
import 'package:flutter/material.dart';

import '../models/notification_model.dart';
import '../models/item_model.dart';
import '../services/notification_service.dart';
import 'item_details_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState
    extends State<NotificationsScreen> {
  late Stream<List<NotificationModel>> notificationsStream;

  bool markingAllRead = false;
  final Set<String> openingNotifications = {};

  @override
  void initState() {
    super.initState();
    subscribeNotifications();
  }

  void subscribeNotifications() {
    notificationsStream = NotificationService.watchNotifications();
  }

  Future<void> refreshNotifications() async {
    setState(() {
      subscribeNotifications();
    });

    try {
      await NotificationService.getNotifications();
    } catch (e) {
      debugPrint('Refresh error: $e');
    }
  }

  // Open the related item when notification is tapped.
  Future<void> openNotification(
    NotificationModel notification,
  ) async {
    if (openingNotifications.contains(notification.id)) return;

    setState(() {
      openingNotifications.add(notification.id);
    });

    try {
      // Mark notification as read.
      if (!notification.isRead) {
        await NotificationService.markAsRead(notification.id);
      }

      if (!mounted) return;

      // Fetch related item using notification item_id.
      final ItemModel? item =
          await NotificationService.getNotificationItem(
        notification.itemId,
      );

      if (!mounted) return;

      if (item == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Item details are unavailable for this notification.',
            ),
          ),
        );
        return;
      }

      // Navigate to item details.
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ItemDetailsScreen(item: item),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to open notification: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          openingNotifications.remove(notification.id);
        });
      }
    }
  }

  Future<void> markAllRead() async {
    if (markingAllRead) return;

    setState(() {
      markingAllRead = true;
    });

    try {
      await NotificationService.markAllAsRead();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All notifications marked as read.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          markingAllRead = false;
        });
      }
    }
  }

  String formatDate(DateTime? date) {
    if (date == null) return '';

    return '${date.day}/${date.month}/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  IconData getNotificationIcon(String title) {
    final value = title.toLowerCase();

    if (value.contains('match')) {
      return Icons.find_in_page_outlined;
    }

    if (value.contains('claim')) {
      return Icons.assignment_outlined;
    }

    if (value.contains('approved') ||
        value.contains('accepted')) {
      return Icons.check_circle_outline;
    }

    if (value.contains('rejected')) {
      return Icons.cancel_outlined;
    }

    return Icons.notifications_active_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FC),
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF3157D5),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: refreshNotifications,
            icon: const Icon(Icons.refresh),
          ),
          TextButton(
            onPressed: markingAllRead ? null : markAllRead,
            child: markingAllRead
                ? const SizedBox(
                    height: 17,
                    width: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Text('Read all'),
          ),
        ],
      ),
      body: StreamBuilder<List<NotificationModel>>(
        stream: notificationsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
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
                      size: 55,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Unable to load notifications:\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 15),
                    ElevatedButton(
                      onPressed: refreshNotifications,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final notifications = snapshot.data ?? [];

          final unreadCount =
              notifications.where((item) => !item.isRead).length;

          if (notifications.isEmpty) {
            return RefreshIndicator(
              onRefresh: refreshNotifications,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 150),
                  Icon(
                    Icons.notifications_none,
                    size: 75,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 15),
                  Center(
                    child: Text(
                      'No notifications yet!',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(height: 8),
                  Center(
                    child: Text(
                      'New notifications will appear here.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              if (unreadCount > 0)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF0FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.mark_email_unread_outlined,
                        color: Color(0xFF3157D5),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '$unreadCount unread notification(s)',
                        style: const TextStyle(
                          color: Color(0xFF3157D5),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: refreshNotifications,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: notifications.length,
                    itemBuilder: (context, index) {
                      final notification = notifications[index];
                      final isOpening = openingNotifications
                          .contains(notification.id);

                      return Card(
                        color: notification.isRead
                            ? Colors.white
                            : const Color(0xFFEAF0FF),
                        elevation: 1,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(14),
                          onTap: isOpening
                              ? null
                              : () => openNotification(notification),
                          leading: CircleAvatar(
                            radius: 24,
                            backgroundColor:
                                const Color(0xFF3157D5)
                                    .withValues(alpha: 0.12),
                            child: isOpening
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    getNotificationIcon(
                                      notification.title,
                                    ),
                                    color: const Color(0xFF3157D5),
                                  ),
                          ),
                          title: Text(
                            notification.title,
                            style: TextStyle(
                              fontWeight: notification.isRead
                                  ? FontWeight.w500
                                  : FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 7),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(notification.message),
                                const SizedBox(height: 8),
                                Text(
                                  formatDate(notification.createdAt),
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                const Text(
                                  'Tap to view details',
                                  style: TextStyle(
                                    color: Color(0xFF3157D5),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          trailing: notification.isRead
                              ? const Icon(
                                  Icons.check_circle_outline,
                                  color: Colors.grey,
                                )
                              : const Icon(
                                  Icons.circle,
                                  color: Color(0xFF3157D5),
                                  size: 12,
                                ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
