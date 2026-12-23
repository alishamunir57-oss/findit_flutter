
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_service.dart';

class AuthService {
  static final SupabaseClient _client = SupabaseService.client;

  // Current logged-in user
  static User? get currentUser => _client.auth.currentUser;

  static Session? get currentSession => _client.auth.currentSession;

  // Authentication state changes
  static Stream<AuthState> get authStateChanges =>
      _client.auth.onAuthStateChange;

  // REGISTER
  static Future<AuthResponse> signUp({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    return await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'full_name': fullName.trim(),
        'phone': phone.trim(),
      },
    );
  }

  // LOGIN
  static Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  // LOGOUT
  static Future<void> logout() async {
    await _client.auth.signOut();
  }

  // RESET PASSWORD
  static Future<void> resetPassword(String email) async {
    await _client.auth.resetPasswordForEmail(email.trim());
  }

  // GET CURRENT USER PROFILE
  static Future<Map<String, dynamic>?> getProfile() async {
    final user = currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    final response = await _client
        .from('users')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    return response;
  }

  // UPDATE CURRENT USER PROFILE
  static Future<void> updateProfile({
    required String fullName,
    required String phone,
  }) async {
    final user = currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    final name = fullName.trim();
    final phoneNumber = phone.trim();

    if (name.isEmpty) {
      throw Exception('Name cannot be empty.');
    }

    if (phoneNumber.isEmpty) {
      throw Exception('Phone number cannot be empty.');
    }

    // Update database profile first.
    await _client
        .from('users')
        .update({
          'full_name': name,
          'phone': phoneNumber,
        })
        .eq('id', user.id);

    // Update Supabase Auth metadata as well.
    // Database profile remains the main source of profile information.
    try {
      await _client.auth.updateUser(
        UserAttributes(
          data: {
            'full_name': name,
            'phone': phoneNumber,
          },
        ),
      );
    } catch (e) {
      // Database update has already succeeded.
      // Metadata can be synchronized separately if needed.
    }
  }

  // CHECK USER ROLE
  static Future<String?> getUserRole() async {
    final profile = await getProfile();

    return profile?['role'] as String?;
  }
}
