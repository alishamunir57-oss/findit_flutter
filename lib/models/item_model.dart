import 'user_display_profile_model.dart';

class ItemModel {
  final String? id;
  final String userId;
  final String title;
  final String category;
  final String type;
  final String? imageUrl;
  final String location;
  final String description;
  final DateTime itemDate;
  final String status;
  final DateTime? createdAt;
  final UserDisplayProfileModel? ownerProfile;

  ItemModel({
    this.id,
    required this.userId,
    required this.title,
    required this.category,
    required this.type,
    this.imageUrl,
    required this.location,
    required this.description,
    required this.itemDate,
    this.status = 'active',
    this.createdAt,
    this.ownerProfile,
  });

  ItemModel copyWith({UserDisplayProfileModel? ownerProfile}) {
    return ItemModel(
      id: id,
      userId: userId,
      title: title,
      category: category,
      type: type,
      imageUrl: imageUrl,
      location: location,
      description: description,
      itemDate: itemDate,
      status: status,
      createdAt: createdAt,
      ownerProfile: ownerProfile ?? this.ownerProfile,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'title': title,
      'category': category,
      'type': type,
      'image_url': imageUrl,
      'location': location,
      'description': description,
      'item_date': itemDate.toIso8601String(),
      'status': status,
    };
  }

  factory ItemModel.fromMap(Map<String, dynamic> map) {
    return ItemModel(
      id: map['id']?.toString(),
      userId: map['user_id'] ?? '',
      title: map['title'] ?? '',
      category: map['category'] ?? '',
      type: map['type'] ?? '',
      imageUrl: map['image_url'],
      location: map['location'] ?? '',
      description: map['description'] ?? '',
      itemDate: DateTime.parse(map['item_date']),
      status: map['status'] ?? 'active',
      createdAt: map['created_at'] == null
          ? null
          : DateTime.parse(map['created_at']),
    );
  }
}
