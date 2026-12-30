import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/item_model.dart';
import '../models/user_display_profile_model.dart';

class ItemService {
  static final SupabaseClient _client = Supabase.instance.client;

  // CREATE REPORT
  static Future<String> createItem(ItemModel item) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    final data = item.toMap();
    data['user_id'] = user.id;

    final response = await _client
        .from('items')
        .insert(data)
        .select('id')
        .single();

    return response['id'].toString();
  }

  // GET MY REPORTS
  static Future<List<ItemModel>> getMyItems() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    final response = await _client
        .from('items')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);

    return (response as List).map((e) => ItemModel.fromMap(e)).toList();
  }

  // GET ALL ACTIVE REPORTS
  static Future<List<ItemModel>> getAllItems() async {
    final response = await _client
        .from('items')
        .select()
        .eq('status', 'active')
        .order('created_at', ascending: false);

    final items = (response as List).map((e) => ItemModel.fromMap(e)).toList();
    if (items.isEmpty) return items;

    final userIds = items.map((item) => item.userId).toSet().toList();
    final profileResponse = await _client.rpc(
      'get_item_display_profiles',
      params: {'p_user_ids': userIds},
    );
    final profiles = List<Map<String, dynamic>>.from(profileResponse as List)
        .map(UserDisplayProfileModel.fromMap)
        .fold<Map<String, UserDisplayProfileModel>>(
          {},
          (result, profile) => result..[profile.userId] = profile,
        );

    return items
        .map((item) => item.copyWith(ownerProfile: profiles[item.userId]))
        .toList();
  }

  // UPDATE REPORT
  static Future<void> updateItem(ItemModel item) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    if (item.id == null) {
      throw Exception('Invalid report ID.');
    }

    await _client
        .from('items')
        .update({
          'title': item.title,
          'category': item.category,
          'location': item.location,
          'description': item.description,
          'item_date': item.itemDate.toIso8601String(),
          'image_url': item.imageUrl,
        })
        .eq('id', item.id!)
        .eq('user_id', user.id);
  }

  // DELETE REPORT
  static Future<void> deleteItem(String itemId) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    await _client
        .from('items')
        .delete()
        .eq('id', itemId)
        .eq('user_id', user.id);
  }

  // MARK REPORT AS RESOLVED
  // MARK REPORT AS RESOLVED
  static Future<void> resolveItem(String itemId) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    await _client
        .from('items')
        .update({'status': 'returned'})
        .eq('id', itemId)
        .eq('user_id', user.id);
  }
}
