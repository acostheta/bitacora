import 'package:supabase_flutter/supabase_flutter.dart';

class AppSupabase {
  const AppSupabase._();

  static SupabaseClient get client => Supabase.instance.client;
}
