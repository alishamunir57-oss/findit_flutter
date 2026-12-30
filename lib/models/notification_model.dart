
class NotificationModel {
  final String id;
  final String userId;
  final String title;
  final String message;
  final bool isRead;
  final DateTime? createdAt;
  final String? itemId;
  final String? claimId;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.isRead,
    this.createdAt,
    this.itemId,
    this.claimId,
  });

  factory NotificationModel.fromMap(
    Map<String, dynamic> map,
  ) {
    return NotificationModel(
      id: map['id'].toString(),
      userId: map['user_id'].toString(),
      title: map['title'] ?? '',
      message: map['message'] ?? '',
      isRead: map['is_read'] ?? false,
      itemId: map['item_id']?.toString(),
      claimId: map['claim_id']?.toString(),
      createdAt: map['created_at'] == null
          ? null
          : DateTime.parse(
              map['created_at'].toString(),
            ),
    );
  }
}
