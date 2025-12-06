import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app/app.dart';

const String _supabaseUrl = 'https://fcogqmvamadozuifipjh.supabase.co';
const String _supabaseAnonKey =
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImZjb2dxbXZhbWFkb3p1aWZpcGpoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjM4Mjg2NzAsImV4cCI6MjA3OTQwNDY3MH0.zbFWNgrWZBvT0ItSl8_Oyugx_1b5XISWP6fTqkRyclQ';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Supabase.initialize(url: _supabaseUrl, anonKey: _supabaseAnonKey);
  } catch (e) {
    debugPrint('Supabase init failed: $e');
  }
  runApp(const App());
}
