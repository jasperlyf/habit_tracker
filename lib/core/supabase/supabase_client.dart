import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseClientWrapper {
  SupabaseClientWrapper({SupabaseClient? client})
    : client = client ?? Supabase.instance.client;

  final SupabaseClient client;
}
