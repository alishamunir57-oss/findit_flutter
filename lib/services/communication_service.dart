import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/claim_chat_state_model.dart';
import '../models/claim_contact_model.dart';
import '../models/claim_conversation_model.dart';
import '../models/claim_message_model.dart';
import '../models/user_display_profile_model.dart';

class CommunicationService {
  static final SupabaseClient _client = Supabase.instance.client;

  static Future<List<ClaimConversationModel>> getConversations() async {
    if (_client.auth.currentUser == null) {
      throw StateError('Please login first.');
    }

    final response = await _client.rpc('get_my_claim_conversations');
    return List<Map<String, dynamic>>.from(response as List)
        .map(ClaimConversationModel.fromMap)
        .toList();
  }

  static Stream<List<ClaimConversationModel>> watchConversations() {
    final user = _client.auth.currentUser;
    if (user == null) {
      return Stream.error(StateError('Please login first.'));
    }

    final controller = StreamController<List<ClaimConversationModel>>();
    final channel = _client.channel(
      'claim-inbox-${user.id}-${DateTime.now().microsecondsSinceEpoch}',
    );
    Timer? refreshTimer;
    var requestId = 0;

    Future<void> refresh() async {
      final currentRequestId = ++requestId;
      try {
        final conversations = await getConversations();
        if (!controller.isClosed && currentRequestId == requestId) {
          controller.add(conversations);
        }
      } catch (error, stackTrace) {
        if (!controller.isClosed && currentRequestId == requestId) {
          controller.addError(error, stackTrace);
        }
      }
    }

    void scheduleRefresh() {
      refreshTimer?.cancel();
      refreshTimer = Timer(
        const Duration(milliseconds: 150),
        () => unawaited(refresh()),
      );
    }

    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'claim_messages',
          callback: (_) => scheduleRefresh(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'claim_conversations',
          callback: (_) => scheduleRefresh(),
        )
        .subscribe();

    unawaited(refresh());
    controller.onCancel = () async {
      refreshTimer?.cancel();
      await _client.removeChannel(channel);
    };

    return controller.stream;
  }

  static Stream<int> watchUnreadCount() {
    return watchConversations().map(
      (conversations) =>
          conversations.fold(0, (total, item) => total + item.unreadCount),
    );
  }

  static Stream<ClaimChatStateModel?> watchChatState(String claimId) {
    final user = _client.auth.currentUser;
    if (user == null) {
      return Stream.error(StateError('Please login first.'));
    }

    return _client
        .from('claim_conversations')
        .stream(primaryKey: ['claim_id'])
        .eq('claim_id', claimId)
        .map(
          (rows) => rows.isEmpty
              ? null
              : ClaimChatStateModel.fromMap({
                  ...rows.first,
                  'current_user_id': user.id,
                }),
        );
  }

  static Future<void> registerPushToken(String token) async {
    if (_client.auth.currentUser == null) {
      throw StateError('Please login first.');
    }
    await _client.rpc('register_my_push_token', params: {'p_token': token});
  }

  static Future<void> unregisterPushToken(String token) async {
    if (_client.auth.currentUser == null) {
      throw StateError('Please login first.');
    }
    await _client.rpc('unregister_my_push_token', params: {'p_token': token});
  }

  static Future<bool> canAccessClaim(String claimId) async {
    if (_client.auth.currentUser == null) return false;

    final response = await _client.rpc(
      'is_approved_claim_participant',
      params: {'p_claim_id': claimId},
    );
    return response == true;
  }

  static Future<void> acceptChatRequest(String claimId) async {
    if (_client.auth.currentUser == null) {
      throw StateError('Please login first.');
    }
    await _client.rpc('accept_claim_chat', params: {'p_claim_id': claimId});
  }

  static Future<Map<String, UserDisplayProfileModel>>
  getClaimParticipantProfiles(String claimId) async {
    if (_client.auth.currentUser == null) {
      throw StateError('Please login first.');
    }

    final response = await _client.rpc(
      'get_claim_participant_profiles',
      params: {'p_claim_id': claimId},
    );
    final profiles = List<Map<String, dynamic>>.from(response as List)
        .map(UserDisplayProfileModel.fromMap);
    return {for (final profile in profiles) profile.userId: profile};
  }

  static Future<void> markMessagesRead(String claimId) async {
    if (_client.auth.currentUser == null) {
      throw StateError('Please login first.');
    }

    await _client.rpc(
      'mark_claim_messages_read',
      params: {'p_claim_id': claimId},
    );
  }

  static Future<String?> getApprovedClaimForItem(String itemId) async {
    final response = await _client.rpc(
      'get_approved_claim_for_item',
      params: {'p_item_id': itemId},
    );
    final claims = List<Map<String, dynamic>>.from(response as List);

    if (claims.isEmpty) return null;
    return claims.first['claim_id']?.toString();
  }

  static Stream<List<ClaimMessageModel>> watchMessages(String claimId) {
    if (_client.auth.currentUser == null) {
      return Stream.error(StateError('Please login first.'));
    }

    return _client
        .from('claim_messages')
        .stream(primaryKey: ['id'])
        .eq('claim_id', claimId)
        .order('created_at', ascending: true)
        .map((rows) => rows.map(ClaimMessageModel.fromMap).toList());
  }

  static Future<void> sendMessage({
    required String claimId,
    required String body,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Please login first.');
    }

    final message = body.trim();
    if (message.isEmpty) {
      throw ArgumentError.value(body, 'body', 'Message cannot be empty.');
    }
    if (message.length > 4000) {
      throw ArgumentError.value(
        body,
        'body',
        'Messages must be 4000 characters or fewer.',
      );
    }

    await _client.from('claim_messages').insert({
      'claim_id': claimId,
      'sender_id': user.id,
      'body': message,
    });
  }

  static Future<ClaimContactModel> getOtherParticipantContact(
    String claimId,
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Please login first.');
    }

    final response = await _client.rpc(
      'get_claim_contact',
      params: {'p_claim_id': claimId},
    );
    final contacts = List<Map<String, dynamic>>.from(response as List);

    if (contacts.isEmpty) {
      throw StateError(
        'Contact details are available only to participants '
        'after a claim is approved.',
      );
    }

    return ClaimContactModel.fromMap(contacts.first);
  }
}
