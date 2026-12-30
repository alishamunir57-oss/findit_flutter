class ClaimMessageModel {
  final String id;
  final String claimId;
  final String senderId;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;

  const ClaimMessageModel({
    required this.id,
    required this.claimId,
    required this.senderId,
    required this.body,
    required this.createdAt,
    this.readAt,
  });

  factory ClaimMessageModel.fromMap(Map<String, dynamic> map) {
    return ClaimMessageModel(
      id: map['id'].toString(),
      claimId: map['claim_id'].toString(),
      senderId: map['sender_id'].toString(),
      body: map['body']?.toString() ?? '',
      createdAt: DateTime.parse(map['created_at'].toString()),
      readAt: map['read_at'] == null
          ? null
          : DateTime.parse(map['read_at'].toString()),
    );
  }
}
