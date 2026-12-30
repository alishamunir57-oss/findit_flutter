
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/claim_model.dart';

class ClaimService {
  static final SupabaseClient _client =
      Supabase.instance.client;

  // SUBMIT A CLAIM FOR A FOUND ITEM

  static Future<void> submitClaim({
    required String itemId,
    required String verificationDetails,
  }) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    if (verificationDetails.trim().isEmpty) {
      throw Exception('Please enter verification details.');
    }

    if (itemId.trim().isEmpty) {
      throw Exception('Invalid item ID.');
    }

    final item = await _client
        .from('items')
        .select('id, user_id, title, type, status')
        .eq('id', itemId)
        .single();

    final itemType = (item['type'] ?? '')
        .toString()
        .trim()
        .toLowerCase();

    final itemStatus = (item['status'] ?? '')
        .toString()
        .trim()
        .toLowerCase();

    final ownerId = (item['user_id'] ?? '')
        .toString()
        .trim();

    if (itemType != 'found') {
      throw Exception(
        'You can only claim found items.',
      );
    }

    if (ownerId == user.id) {
      throw Exception(
        'You cannot claim an item you reported yourself.',
      );
    }

    if (itemStatus != 'active') {
      throw Exception(
        'This item is no longer available for claiming.',
      );
    }

    final existing = await _client
        .from('claims')
        .select('id')
        .eq('item_id', itemId)
        .eq('claimant_id', user.id)
        .eq('status', 'pending');

    if ((existing as List).isNotEmpty) {
      throw Exception(
        'You have already submitted a claim for this item.',
      );
    }

    await _client.from('claims').insert({
      'item_id': itemId,
      'claimant_id': user.id,
      'verification_details': verificationDetails.trim(),
      'status': 'pending',
    });

    // Notify item owner.
    // This requires a secure INSERT policy or database trigger.
    try {
      await _client.from('notifications').insert({
        'user_id': ownerId,
        'item_id': itemId,
        'title': 'New Claim Received',
        'message':
            'Someone has submitted a claim for "${item['title']}". '
            'Open Received Claims to review the request.',
        'is_read': false,
      });
    } catch (e) {
      // Claim is already saved. Do not report the claim
      // submission as failed just because notification failed.
      // The database notification trigger/policy must be fixed.
      throw Exception(
        'Your claim was submitted, but the owner notification '
        'could not be created. Check Supabase notification '
        'permissions. Details: $e',
      );
    }
  }

  // GET CLAIMS SUBMITTED BY CURRENT USER

  static Future<List<ClaimModel>> getMyClaims() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    final response = await _client
        .from('claims')
        .select()
        .eq('claimant_id', user.id)
        .order('created_at', ascending: false);

    return (response as List)
        .map((e) => ClaimModel.fromMap(e))
        .toList();
  }

  // GET CLAIMS RECEIVED BY ITEM OWNER

  static Future<List<Map<String, dynamic>>>
      getReceivedClaims() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    final items = await _client
        .from('items')
        .select('id, title, user_id, type')
        .eq('user_id', user.id);

    final itemList = (items as List).where((item) {
      final type = (item['type'] ?? '')
          .toString()
          .trim()
          .toLowerCase();

      return type == 'found';
    }).toList();

    if (itemList.isEmpty) {
      return [];
    }

    final itemIds = itemList
        .map((item) => item['id'].toString())
        .toList();

    final claims = await _client
        .from('claims')
        .select()
        .inFilter('item_id', itemIds)
        .order('created_at', ascending: false);

    final result = <Map<String, dynamic>>[];

    for (final claim in claims as List) {
      final matchingItem = itemList.firstWhere(
        (item) =>
            item['id'].toString() ==
            claim['item_id'].toString(),
      );

      result.add({
        'claim': ClaimModel.fromMap(claim),
        'item_title':
            matchingItem['title'] ?? 'Unknown item',
      });
    }

    return result;
  }

  // APPROVE OR REJECT A CLAIM

  static Future<void> updateClaimStatus({
    required String claimId,
    required String newStatus,
  }) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    newStatus = newStatus.trim().toLowerCase();

    if (newStatus != 'approved' &&
        newStatus != 'rejected') {
      throw Exception('Invalid claim status.');
    }

    final claim = await _client
        .from('claims')
        .select('id, item_id, claimant_id, status')
        .eq('id', claimId)
        .single();

    if ((claim['status'] ?? '')
            .toString()
            .trim()
            .toLowerCase() !=
        'pending') {
      throw Exception(
        'This claim has already been reviewed.',
      );
    }

    final item = await _client
        .from('items')
        .select('id, user_id, title, status')
        .eq('id', claim['item_id'])
        .single();

    if (item['user_id'].toString() != user.id) {
      throw Exception(
        'You are not allowed to review this claim.',
      );
    }

    final claimantId = claim['claimant_id'].toString();

    if (claimantId == user.id) {
      throw Exception(
        'You cannot review your own claim.',
      );
    }

    if (newStatus == 'approved' &&
        (item['status'] ?? '').toString().toLowerCase() !=
            'active') {
      throw Exception(
        'This item is no longer available.',
      );
    }

    final itemTitle =
        (item['title'] ?? 'your claimed item').toString();

    // Save decision.
    final updated = await _client
        .from('claims')
        .update({'status': newStatus})
        .eq('id', claimId)
        .eq('status', 'pending')
        .select('id');

    if ((updated as List).isEmpty) {
      throw Exception(
        'This claim has already been reviewed. '
        'Refresh and try again.',
      );
    }

    // Mark item as claimed after approval.
    if (newStatus == 'approved') {
      await _client
          .from('items')
          .update({'status': 'claimed'})
          .eq('id', claim['item_id'])
          .eq('user_id', user.id);
    }

    final notificationTitle =
        newStatus == 'approved'
            ? 'Claim approved'
            : 'Claim rejected';

    final notificationMessage =
        newStatus == 'approved'
            ? 'Your claim for "$itemTitle" has been approved. '
                'You can now contact the item owner to arrange collection.'
            : 'Your claim for "$itemTitle" was not approved by the item owner.';

    // Notify claimant.
    try {
      await _client.from('notifications').insert({
        'user_id': claimantId,
        'item_id': claim['item_id'],
        'title': notificationTitle,
        'message': notificationMessage,
        'is_read': false,
      });
    } catch (e) {
      throw Exception(
        'Claim decision was saved, but notification '
        'could not be sent. Check notifications table '
        'INSERT permission (RLS). Details: $e',
      );
    }
  }
}
