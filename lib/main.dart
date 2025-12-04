import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app/app.dart';
import 'core/notifications/notification_service.dart';

// TODO: Replace with your Supabase project values.
const String _supabaseUrl = 'https://fcogqmvamadozuifipjh.supabase.co';
const String _supabaseAnonKey =
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImZjb2dxbXZhbWFkb3p1aWZpcGpoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjM4Mjg2NzAsImV4cCI6MjA3OTQwNDY3MH0.zbFWNgrWZBvT0ItSl8_Oyugx_1b5XISWP6fTqkRyclQ';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Supabase.initialize(url: _supabaseUrl, anonKey: _supabaseAnonKey);
  } catch (e) {
    // Log and continue running the app even if Supabase init fails.
    debugPrint('Supabase init failed: $e');
  }
  runApp(const App());
}
