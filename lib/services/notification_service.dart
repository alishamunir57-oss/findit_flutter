
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/notification_model.dart';
import '../models/item_model.dart';
import '../models/match_model.dart';

class NotificationService {
  static final SupabaseClient _client =
      Supabase.instance.client;

  // Get current user's notifications.
  static Future<List<NotificationModel>> getNotifications() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    final response = await _client
        .from('notifications')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);

    return (response as List)
        .map((item) => NotificationModel.fromMap(item))
        .toList();
  }

  // Real-time notification stream.
  static Stream<List<NotificationModel>> watchNotifications() {
    final user = _client.auth.currentUser;

    if (user == null) {
      return Stream.error(Exception('Please login first.'));
    }

    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .map(
          (rows) => rows
              .map((item) => NotificationModel.fromMap(item))
              .toList(),
        );
  }

  // Get unread notification count.
  static Future<int> getUnreadCount() async {
    final user = _client.auth.currentUser;

    if (user == null) return 0;

    final response = await _client
        .from('notifications')
        .select('id')
        .eq('user_id', user.id)
        .eq('is_read', false)
        .count(CountOption.exact);

    return response.count;
  }

  // Mark one notification as read.
  static Future<void> markAsRead(String notificationId) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId)
        .eq('user_id', user.id);
  }

  // Mark all notifications as read.
  static Future<void> markAllAsRead() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', user.id)
        .eq('is_read', false);
  }

  // Fetch item related to a notification.
  static Future<ItemModel?> getNotificationItem(
    String? itemId,
  ) async {
    if (itemId == null || itemId.isEmpty) {
      return null;
    }

    final response = await _client
        .from('items')
        .select()
        .eq('id', itemId)
        .maybeSingle();

    if (response == null) {
      return null;
    }

    return ItemModel.fromMap(response);
  }

  // Automatically create matching notifications.
  static Future<void> createMatchNotifications({
    required ItemModel newItem,
    required String newItemId,
    required List<MatchModel> matches,
  }) async {
    final currentUser = _client.auth.currentUser;

    if (currentUser == null) return;

    final Map<String, double> ownerScores = {};

    for (final match in matches) {
      final ownerId = match.item.userId;

      if (ownerId == currentUser.id) continue;

      if (!ownerScores.containsKey(ownerId) ||
          match.score > ownerScores[ownerId]!) {
        ownerScores[ownerId] = match.score;
      }
    }

    for (final entry in ownerScores.entries) {
      final ownerId = entry.key;

      final existing = await _client
          .from('notifications')
          .select('id')
          .eq('user_id', ownerId)
          .eq('item_id', newItemId)
          .eq('title', 'Potential Item Match')
          .maybeSingle();

      if (existing != null) continue;

      await _client.from('notifications').insert({
        'user_id': ownerId,
        'item_id': newItemId,
        'title': 'Potential Item Match',
        'message':
            'A new ${newItem.type} report "${newItem.title}" '
            'may match your item. Similarity score: '
            '${entry.value.round()}%.',
        'is_read': false,
      });
    }
  }
}
