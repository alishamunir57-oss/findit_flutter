import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/image_picker_service.dart';
import '../services/image_upload_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animations.dart';
import '../widgets/sky_background.dart';
import 'auth_gate.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<Map<String, dynamic>?> profileFuture;
  bool _uploadingProfilePicture = false;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  void loadProfile() {
    profileFuture = AuthService.getProfile();
  }

  Future<void> refreshProfile() async {
    setState(loadProfile);
    await profileFuture;
  }

  Future<void> _changeProfilePicture() async {
    try {
      final image = await ImagePickerService.pickFromGallery();
      if (image == null || !mounted) return;

      setState(() => _uploadingProfilePicture = true);
      await AuthService.updateProfileImage(image);
      if (!mounted) return;
      setState(loadProfile);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile picture updated.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update profile picture: $error')),
      );
    } finally {
      if (mounted && _uploadingProfilePicture) {
        setState(() => _uploadingProfilePicture = false);
      }
    }
  }

  Widget _buildProfileAvatar(String? imagePath) {
    Widget fallback() => CircleAvatar(
      radius: 55,
      backgroundColor: context.findItSurfaceSoft,
      child: Icon(Icons.person, size: 65, color: context.findItAccent),
    );

    if (imagePath == null || imagePath.isEmpty) return fallback();

    return FutureBuilder<String>(
      future: ImageUploadService.getImageUrl(imagePath),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return CircleAvatar(
            radius: 55,
            backgroundColor: context.findItSurfaceSoft,
            child: CircularProgressIndicator(color: context.findItAccent),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) return fallback();
        return CircleAvatar(
          radius: 55,
          backgroundColor: context.findItSurfaceSoft,
          backgroundImage: NetworkImage(snapshot.data!),
        );
      },
    );
  }

  // EDIT PROFILE
  Future<void> editProfile(Map<String, dynamic> profile) async {
    final nameController = TextEditingController(
      text: profile['full_name'] ?? '',
    );

    final phoneController = TextEditingController(text: profile['phone'] ?? '');

    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        bool saving = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: context.findItSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                'Edit Profile',
                style: TextStyle(
                  color: context.findItText,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: 'Full Name',
                        prefixIcon: Icon(
                          Icons.person_outline,
                          color: context.findItAccent,
                        ),
                        filled: true,
                        fillColor: context.findItSurfaceSoft,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter your name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 15),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Phone Number',
                        prefixIcon: Icon(
                          Icons.phone_outlined,
                          color: context.findItAccent,
                        ),
                        filled: true,
                        fillColor: context.findItSurfaceSoft,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter phone number';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext, false),
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: context.findItTextSoft),
                  ),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) {
                            return;
                          }

                          setDialogState(() => saving = true);

                          try {
                            await AuthService.updateProfile(
                              fullName: nameController.text,
                              phone: phoneController.text,
                            );

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } catch (e) {
                            if (!dialogContext.mounted) return;
                            setDialogState(() => saving = false);

                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              SnackBar(content: Text('Update failed: $e')),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.findItAccent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    phoneController.dispose();

    if (result == true && mounted) {
      setState(loadProfile);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  // LOGOUT
  Future<void> logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.findItSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Logout',
          style: TextStyle(
            color: context.findItText,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to logout?',
          style: TextStyle(color: context.findItTextSoft),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.coral,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await AuthService.logout();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const AuthGate()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Logout failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,

      appBar: AppBar(
        title: Text(
          'My Profile',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: context.findItAccent,
            fontSize: 25,
          ),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: context.findItAccent,
        elevation: 0,
      ),

      body: SkyBackground(
        child: FutureBuilder<Map<String, dynamic>?>(
          future: profileFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return               Center(
                child: CircularProgressIndicator(
                  color: context.findItAccent,
                ),
              );
            }

            if (snapshot.hasError || !snapshot.hasData) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 55,
                      color: AppColors.coral,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Unable to load profile.',
                      style: TextStyle(color: context.findItText),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: refreshProfile,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              );
            }

            final profile = snapshot.data!;

            final name = profile['full_name'] ?? 'User';
            final email = profile['email'] ?? '';
            final phone = profile['phone'] ?? 'Not provided';
            final role = profile['role'] ?? 'User';

            return RefreshIndicator(
              color: context.findItAccent,
              onRefresh: refreshProfile,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const SizedBox(height: 20),

                  // PROFILE AVATAR
                  FadeSlideIn(
                    index: 0,
                    child: Center(
                      child: Column(
                        children: [
                          _buildProfileAvatar(
                            profile['avatar_path']?.toString(),
                          ),
                          TextButton.icon(
                            onPressed: _uploadingProfilePicture
                                ? null
                                : _changeProfilePicture,
                            icon: _uploadingProfilePicture
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.add_a_photo_outlined),
                            label: Text(
                              _uploadingProfilePicture
                                  ? 'Uploading picture...'
                                  : 'Change profile picture',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  // USER NAME
                  FadeSlideIn(
                    index: 1,
                    child: Center(
                      child: Text(
                        name.toString(),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                          color: context.findItText,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 5),

                  FadeSlideIn(
                    index: 2,
                    child: Center(
                      child: Text(
                        email.toString(),
                        style: TextStyle(color: context.findItTextSoft),
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  // PERSONAL INFORMATION
                  FadeSlideIn(
                    index: 3,
                    child: Text(
                      'Personal Information',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: context.findItText,
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  FadeSlideIn(
                    index: 4,
                    child: _profileTile(
                      context,
                      Icons.person_outline,
                      'Full Name',
                      name.toString(),
                    ),
                  ),

                  FadeSlideIn(
                    index: 5,
                    child: _profileTile(
                      context,
                      Icons.email_outlined,
                      'Email Address',
                      email.toString(),
                    ),
                  ),

                  FadeSlideIn(
                    index: 6,
                    child: _profileTile(
                      context,
                      Icons.phone_outlined,
                      'Phone Number',
                      phone.toString(),
                    ),
                  ),

                  FadeSlideIn(
                    index: 7,
                    child: _profileTile(
                      context,
                      Icons.verified_user_outlined,
                      'Account Role',
                      role.toString(),
                    ),
                  ),

                  const SizedBox(height: 25),

                  // EDIT PROFILE
                  FadeSlideIn(
                    index: 8,
                    child: PressScale(
                      child: SizedBox(
                        height: 52,
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => editProfile(profile),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text(
                            'Edit Profile',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: context.findItAccent,
                            foregroundColor: Colors.white,
                            elevation: 3,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  // LOGOUT
                  FadeSlideIn(
                    index: 9,
                    child: PressScale(
                      child: SizedBox(
                        height: 52,
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: logout,
                          icon: const Icon(
                            Icons.logout,
                            color: AppColors.coral,
                          ),
                          label: const Text(
                            'Logout',
                            style: TextStyle(
                              color: AppColors.coral,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.coral),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // PROFILE INFORMATION CARD
  Widget _profileTile(
    BuildContext context,
    IconData icon,
    String title,
    String value,
  ) {
    return Card(
      color: context.findItSurface,
      elevation: 2,
      shadowColor: AppColors.blue.withValues(alpha: 0.08),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        leading: Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: context.findItAccent.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: context.findItAccent),
        ),
        title: Text(
          title,
          style: TextStyle(color: context.findItTextSoft, fontSize: 13),
        ),
        subtitle: Text(
          value,
          style: TextStyle(
            color: context.findItText,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}
