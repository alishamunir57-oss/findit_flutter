class UserDisplayProfileModel {
  final String userId;
  final String fullName;
  final String? avatarPath;

  const UserDisplayProfileModel({
    required this.userId,
    required this.fullName,
    this.avatarPath,
  });

  factory UserDisplayProfileModel.fromMap(Map<String, dynamic> map) {
    return UserDisplayProfileModel(
      userId: map['user_id']?.toString() ?? '',
      fullName: map['full_name']?.toString().trim().isNotEmpty == true
          ? map['full_name'].toString().trim()
          : 'FindIT user',
      avatarPath: map['avatar_path']?.toString(),
    );
  }
}
