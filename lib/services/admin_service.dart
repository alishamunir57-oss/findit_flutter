
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminService {
  static final SupabaseClient client =
      Supabase.instance.client;

  // =====================================
  // ADMIN VERIFICATION
  // =====================================

  static Future<void> checkAdmin() async {
    final user = client.auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    final result = await client.rpc('is_admin');

    if (result != true) {
      throw Exception(
        'Administrator permission required.',
      );
    }
  }

  // =====================================
  // EDGE FUNCTION HELPER
  // =====================================

  static Future<Map<String, dynamic>> callAdminFunction(
    Map<String, dynamic> body,
  ) async {
    await checkAdmin();

    final result = await client.functions.invoke(
      'admin-user-action',
      body: body,
    );

    if (result.status < 200 || result.status >= 300) {
      throw Exception(
        'Function failed (${result.status}): ${result.data}',
      );
    }

    final data = Map<String, dynamic>.from(result.data);

    if (data['success'] != true) {
      throw Exception(
        data['error'] ?? 'Admin operation failed.',
      );
    }

    return data;
  }

  // =====================================
  // DASHBOARD STATISTICS
  // =====================================

  static Future<Map<String, int>>
      getDashboardStats() async {
    await checkAdmin();

    final users = await client
        .from('users')
        .select('id');

    final items = await client
        .from('items')
        .select('id,type,status');

    final reports = await client
        .from('reports')
        .select('id');

    final list = List<Map<String, dynamic>>.from(items);

    return {
      'users': users.length,
      'items': list.length,
      'lost': list.where(
        (e) => e['type'] == 'lost',
      ).length,
      'found': list.where(
        (e) => e['type'] == 'found',
      ).length,
      'active': list.where(
        (e) => e['status'] == 'active',
      ).length,
      'claimed': list.where(
        (e) => e['status'] == 'claimed',
      ).length,
      'returned': list.where(
        (e) => e['status'] == 'returned',
      ).length,
      'closed': list.where(
        (e) => e['status'] == 'closed',
      ).length,
      'resolved': list.where(
        (e) => e['status'] == 'resolved',
      ).length,
      'complaints': reports.length,
    };
  }

  // =====================================
  // USER MANAGEMENT
  // =====================================

  static Future<List<Map<String, dynamic>>>
      getUsers() async {
    await checkAdmin();

    final result = await client
        .from('users')
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(result);
  }

  static Future<void> deleteUser(String userId) async {
    await callAdminFunction({
      'action': 'delete',
      'user_id': userId,
    });
  }

  static Future<void> blockUser(String userId) async {
    await callAdminFunction({
      'action': 'block',
      'user_id': userId,
    });
  }

  static Future<void> unblockUser(String userId) async {
    await callAdminFunction({
      'action': 'unblock',
      'user_id': userId,
    });
  }

  // =====================================
  // ITEM MANAGEMENT
  // =====================================

  static Future<List<Map<String, dynamic>>>
      getItems() async {
    await checkAdmin();

    final result = await client
        .from('items')
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(result);
  }

  static Future<void> updateItemStatus(
    String itemId,
    String status,
  ) async {
    await checkAdmin();

    const allowed = [
      'active',
      'claimed',
      'returned',
      'closed',
      'resolved',
    ];

    if (!allowed.contains(status)) {
      throw Exception('Invalid item status.');
    }

    await client
        .from('items')
        .update({'status': status})
        .eq('id', itemId);
  }

  static Future<void> deleteItem(
    String itemId,
    String ownerId,
    String itemTitle,
  ) async {
    await checkAdmin();

    await sendNotification(
      userId: ownerId,
      title: 'Report removed by Admin',
      message:
          'Your report "$itemTitle" was removed by the administrator.',
    );

    await client
        .from('items')
        .delete()
        .eq('id', itemId);
  }

  // =====================================
  // COMPLAINT MANAGEMENT
  // =====================================

  static Future<List<Map<String, dynamic>>>
      getReports() async {
    await checkAdmin();

    final result = await client
        .from('reports')
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(result);
  }

  static Future<void> updateReportStatus(
    String reportId,
    String status,
  ) async {
    await checkAdmin();

    await client
        .from('reports')
        .update({'status': status})
        .eq('id', reportId);
  }

  static Future<void> deleteReport(
    Map<String, dynamic> report,
  ) async {
    await checkAdmin();

    final reporterId =
        report['reporter_id']?.toString();

    final reportedUserId =
        report['reported_user_id']?.toString();

    if (reporterId != null &&
        reporterId.isNotEmpty) {
      await sendNotification(
        userId: reporterId,
        title: 'Complaint removed',
        message:
            'Your complaint was reviewed and removed by the administrator.',
      );
    }

    if (reportedUserId != null &&
        reportedUserId.isNotEmpty &&
        reportedUserId != reporterId) {
      await sendNotification(
        userId: reportedUserId,
        title: 'Complaint update',
        message:
            'A complaint concerning your account was removed by the administrator.',
      );
    }

    await client
        .from('reports')
        .delete()
        .eq('id', report['id'].toString());
  }

  // =====================================
  // NOTIFICATION MANAGEMENT
  // =====================================

  static Future<void> sendNotification({
    required String userId,
    required String title,
    required String message,
    String? itemId,
  }) async {
    await checkAdmin();

    await client.from('notifications').insert({
      'user_id': userId,
      'title': title,
      'message': message,
      'is_read': false,
      'item_id': itemId,
    });
  }

  static Future<void> sendAnnouncement({
    required String title,
    required String message,
  }) async {
    await callAdminFunction({
      'action': 'announcement',
      'title': title,
      'message': message,
    });
  }

  static Future<List<Map<String, dynamic>>>
      getNotifications() async {
    await checkAdmin();

    final result = await client
        .from('notifications')
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(result);
  }

  static Future<void> deleteNotification(
    String id,
  ) async {
    await checkAdmin();

    await client
        .from('notifications')
        .delete()
        .eq('id', id);
  }
}
