class ClaimContactModel {
  final String userId;
  final String fullName;
  final String phone;

  const ClaimContactModel({
    required this.userId,
    required this.fullName,
    required this.phone,
  });

  factory ClaimContactModel.fromMap(Map<String, dynamic> map) {
    return ClaimContactModel(
      userId: map['contact_user_id'].toString(),
      fullName: map['full_name']?.toString() ?? 'FindIT user',
      phone: map['phone']?.toString() ?? '',
    );
  }
}
