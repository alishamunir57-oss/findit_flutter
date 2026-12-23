import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: 'https://rvczvauvybapojazhila.supabase.co',
      publishableKey: 'sb_publishable_ZfOBo7Z7wxLRSSKBI4STag_EYJYIs-1',
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
