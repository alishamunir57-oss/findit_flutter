class ClaimModel {
  final String? id;
  final String itemId;
  final String claimantId;
  final String verificationDetails;
  final String status;
  final DateTime? createdAt;

  ClaimModel({
    this.id,
    required this.itemId,
    required this.claimantId,
    required this.verificationDetails,
    this.status = 'pending',
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'item_id': itemId,
        'claimant_id': claimantId,
        'verification_details': verificationDetails,
        'status': status,
      };

  factory ClaimModel.fromMap(Map<String, dynamic> map) {
    return ClaimModel(
      id: map['id']?.toString(),
      itemId: map['item_id']?.toString() ?? '',
      claimantId: map['claimant_id']?.toString() ?? '',
      verificationDetails: map['verification_details']?.toString() ?? '',
      status: map['status']?.toString() ?? 'pending',
      createdAt: map['created_at'] == null
          ? null
          : DateTime.parse(map['created_at'].toString()),
    );
  }
}
