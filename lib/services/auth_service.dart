import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'firebase_service.dart';
import 'hive_service.dart';
import 'image_upload_service.dart';
import 'supabase_service.dart';

class AuthService {
  static final SupabaseClient _client = SupabaseService.client;
  static const String _pendingProfileImagePrefix = 'pending_profile_image:';

  // Used by Supabase to return users to the FindIT app after OAuth login.
  static const String _oauthRedirectUrl = 'findit://login-callback/';

  static User? get currentUser => _client.auth.currentUser;

  static Session? get currentSession => _client.auth.currentSession;

  static Stream<AuthState> get authStateChanges =>
      _client.auth.onAuthStateChange;

  // Email and password sign-up.
  static Future<AuthResponse> signUp({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    return await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': fullName.trim(), 'phone': phone.trim()},
    );
  }

  static Future<void> updateProfileImage(XFile image) async {
    final user = currentUser;
    if (user == null) {
      throw StateError('Please login before uploading a profile picture.');
    }

    final previousProfile = await _client
        .from('users')
        .select('avatar_path')
        .eq('id', user.id)
        .maybeSingle();
    final imagePath = await ImageUploadService.uploadImage(image);

    await _client
        .from('users')
        .update({'avatar_path': imagePath})
        .eq('id', user.id);

    final email = user.email;
    if (email != null && email.isNotEmpty) {
      await Hive.box(HiveService.boxName)
          .delete(_pendingProfileImageKey(email));
    }

    final previousPath = previousProfile?['avatar_path']?.toString();
    if (previousPath != null &&
        previousPath.isNotEmpty &&
        previousPath != imagePath &&
        previousPath.startsWith('${user.id}/')) {
      try {
        await ImageUploadService.deleteImage(previousPath);
      } catch (error) {
        debugPrint('Could not remove the previous profile picture: $error');
      }
    }
  }

  static Future<void> savePendingProfileImage({
    required String email,
    required XFile image,
  }) async {
    final bytes = await image.readAsBytes();
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw ArgumentError('Profile pictures must be smaller than 5 MB.');
    }

    final box = Hive.box(HiveService.boxName);
    await box.put(_pendingProfileImageKey(email), {
      'name': image.name,
      'mime_type': image.mimeType,
      'bytes': bytes,
    });
  }

  static Future<bool> uploadPendingProfileImageForCurrentUser() async {
    final user = currentUser;
    final email = user?.email;
    if (user == null || email == null || email.trim().isEmpty) return false;

    final box = Hive.box(HiveService.boxName);
    final key = _pendingProfileImageKey(email);
    final pending = box.get(key);
    if (pending == null) return false;
    if (pending is! Map ||
        pending['name'] is! String ||
        pending['bytes'] is! List) {
      throw const FormatException('Saved profile picture data is invalid.');
    }

    final image = XFile.fromData(
      Uint8List.fromList(List<int>.from(pending['bytes'] as List)),
      name: pending['name'] as String,
      mimeType: pending['mime_type']?.toString(),
    );
    await updateProfileImage(image);
    await box.delete(key);
    return true;
  }

  static String _pendingProfileImageKey(String email) =>
      '$_pendingProfileImagePrefix${email.trim().toLowerCase()}';

  // Email and password login.
  static Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Google login.
  static Future<bool> loginWithGoogle() async {
    return _signInWithOAuth(OAuthProvider.google);
  }

  // GitHub login.
  static Future<bool> loginWithGitHub() async {
    return _signInWithOAuth(OAuthProvider.github);
  }

  static Future<bool> _signInWithOAuth(OAuthProvider provider) async {
    final launched = await _client.auth.signInWithOAuth(
      provider,
      redirectTo: kIsWeb ? null : _oauthRedirectUrl,
    );

    if (!launched) {
      throw const AuthException('Could not open the sign-in page.');
    }

    return launched;
  }

  // Logout.
  static Future<void> logout() async {
    await FirebaseService.unregisterCurrentToken();
    await _client.auth.signOut();
  }

  // Password reset.
  static Future<void> resetPassword(String email) async {
    await _client.auth.resetPasswordForEmail(email.trim());
  }

  // Get the logged-in user's profile from public.users.
  static Future<Map<String, dynamic>?> getProfile() async {
    final user = currentUser;

    if (user == null) {
      return null;
    }

    return await _client.from('users').select().eq('id', user.id).maybeSingle();
  }

  // Update profile information.
  static Future<void> updateProfile({
    required String fullName,
    required String phone,
  }) async {
    final user = currentUser;

    if (user == null) {
      throw Exception('No user is currently logged in.');
    }

    await _client
        .from('users')
        .update({'full_name': fullName.trim(), 'phone': phone.trim()})
        .eq('id', user.id);

    await _client.auth.updateUser(
      UserAttributes(
        data: {'full_name': fullName.trim(), 'phone': phone.trim()},
      ),
    );
  }

  // Get the logged-in user's role.
  static Future<String?> getUserRole() async {
    final profile = await getProfile();
    return profile?['role'] as String?;
  }
}
