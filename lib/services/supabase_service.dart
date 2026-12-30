import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static bool _isOAuthCallback(Uri uri) {
    return kIsWeb ||
        (uri.scheme == 'findit' && uri.host == 'login-callback');
  }

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: 'https://rvczvauvybapojazhila.supabase.co',
      publishableKey: 'sb_publishable_ZfOBo7Z7wxLRSSKBI4STag_EYJYIs-1',
      authOptions: FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
        detectSessionInUriPredicate: _isOAuthCallback,
      ),
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
