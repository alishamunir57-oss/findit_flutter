class ClaimChatStateModel {
  final String? initiatedBy;
  final DateTime? acceptedAt;
  final int initialMessageCount;
  final bool canSend;
  final bool canAccept;

  const ClaimChatStateModel({
    required this.initiatedBy,
    required this.acceptedAt,
    required this.initialMessageCount,
    required this.canSend,
    required this.canAccept,
  });

  factory ClaimChatStateModel.fromMap(Map<String, dynamic> map) {
    final messageCount = map['initial_message_count'];
    final initiatedBy = map['initiated_by']?.toString();
    final acceptedAt = map['accepted_at'] == null
        ? null
        : DateTime.parse(map['accepted_at'].toString());
    final initialMessageCount = messageCount is num
        ? messageCount.toInt()
        : int.tryParse(messageCount?.toString() ?? '') ?? 0;

    return ClaimChatStateModel(
      initiatedBy: initiatedBy,
      acceptedAt: acceptedAt,
      initialMessageCount: initialMessageCount,
      canSend: map['can_send'] is bool
          ? map['can_send'] as bool
          : acceptedAt != null ||
                initiatedBy == null ||
                (initiatedBy == map['current_user_id'] &&
                    initialMessageCount < 2),
      canAccept: map['can_accept'] is bool
          ? map['can_accept'] as bool
          : initiatedBy != null &&
                acceptedAt == null &&
                initiatedBy != map['current_user_id'],
    );
  }
}
