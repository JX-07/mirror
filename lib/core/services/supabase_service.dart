import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: 'https://yqbstsleratqwnfcgudk.supabase.co',
      anonKey: 'sb_publishable_v5MfuD0ROSHU7-nvLv3hWA_7eM-2jzX',
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
