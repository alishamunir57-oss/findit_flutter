class ClaimConversationModel {
  final String claimId;
  final String otherUserName;
  final String itemTitle;
  final String latestMessage;
  final DateTime? lastMessageAt;
  final int unreadCount;
  final bool canAccept;

  const ClaimConversationModel({
    required this.claimId,
    required this.otherUserName,
    required this.itemTitle,
    required this.latestMessage,
    required this.lastMessageAt,
    required this.unreadCount,
    required this.canAccept,
  });

  factory ClaimConversationModel.fromMap(Map<String, dynamic> map) {
    final unreadCount = map['unread_count'];

    return ClaimConversationModel(
      claimId: map['claim_id'].toString(),
      otherUserName: map['other_user_name']?.toString() ?? 'FindIT user',
      itemTitle: map['item_title']?.toString() ?? 'Claim conversation',
      latestMessage: map['latest_message']?.toString() ?? '',
      lastMessageAt: map['last_message_at'] == null
          ? null
          : DateTime.parse(map['last_message_at'].toString()),
      unreadCount: unreadCount is num
          ? unreadCount.toInt()
          : int.tryParse(unreadCount?.toString() ?? '') ?? 0,
      canAccept: map['can_accept'] == true,
    );
  }
}
