import 'package:flutter/material.dart';

import '../services/image_upload_service.dart';
import '../theme/app_theme.dart';

class ProfileAvatar extends StatefulWidget {
  final String? imagePath;
  final double radius;

  const ProfileAvatar({super.key, this.imagePath, this.radius = 20});

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  late Future<String?> _imageUrl;

  @override
  void initState() {
    super.initState();
    _imageUrl = _loadImageUrl(widget.imagePath);
  }

  @override
  void didUpdateWidget(covariant ProfileAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imagePath != widget.imagePath) {
      _imageUrl = _loadImageUrl(widget.imagePath);
    }
  }

  Future<String?> _loadImageUrl(String? imagePath) async {
    if (imagePath == null || imagePath.isEmpty) return null;
    return ImageUploadService.getImageUrl(imagePath);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _imageUrl,
      builder: (context, snapshot) {
        final imageUrl = snapshot.data;
        return CircleAvatar(
          radius: widget.radius,
          backgroundColor: context.findItAccentSoft,
          backgroundImage: imageUrl == null ? null : NetworkImage(imageUrl),
          child: imageUrl == null
              ? Icon(
                  Icons.person_outline,
                  size: widget.radius,
                  color: context.findItAccent,
                )
              : null,
        );
      },
    );
  }
}
