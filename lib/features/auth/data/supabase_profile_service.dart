import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Simple Supabase helper to upsert the current user's profile.
class SupabaseProfileService {
  SupabaseProfileService({SupabaseClient? client})
      : _client = client ?? _tryGetClient();

  final SupabaseClient? _client;

  static SupabaseClient? _tryGetClient() {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<void> upsertProfile({
    required String identityStatement,
    required List<String> traits,
    String? name,
    int? masteryTarget,
    DateTime? defaultStartTime,
    DateTime? defaultEndTime,
    ThemeMode? themeMode,
  }) async {
    final client = _client;
    if (client == null) return;
    final user = client.auth.currentUser;
    if (user == null) return;
    await client.from('profiles').upsert({
      'id': user.id,
      'email': user.email,
      if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
      'identity_statement': identityStatement,
      'traits': traits,
      if (masteryTarget != null) 'mastery_target': masteryTarget,
      if (defaultStartTime != null)
        'default_start_time': defaultStartTime.toUtc().toIso8601String(),
      if (defaultEndTime != null)
        'default_end_time': defaultEndTime.toUtc().toIso8601String(),
      if (themeMode != null) 'theme_mode': themeMode.name,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<Map<String, dynamic>?> fetchCurrentProfile() async {
    final client = _client;
    if (client == null) return null;
    final user = client.auth.currentUser;
    if (user == null) return null;
    try {
      final res = await client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      return res;
    } catch (_) {
      return null;
    }
  }

  Future<void> updateMasteryTarget(int masteryTarget) async {
    final client = _client;
    if (client == null) return;
    final user = client.auth.currentUser;
    if (user == null) return;
    await client.from('profiles').upsert({
      'id': user.id,
      'email': user.email,
      'mastery_target': masteryTarget,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateDefaultTimes({
    required DateTime start,
    required DateTime end,
  }) async {
    final client = _client;
    if (client == null) return;
    final user = client.auth.currentUser;
    if (user == null) return;
    await client.from('profiles').upsert({
      'id': user.id,
      'email': user.email,
      'default_start_time': start.toUtc().toIso8601String(),
      'default_end_time': end.toUtc().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateThemePreference(ThemeMode mode) async {
    final client = _client;
    if (client == null) return;
    final user = client.auth.currentUser;
    if (user == null) return;
    await client.from('profiles').upsert({
      'id': user.id,
      'email': user.email,
      'theme_mode': mode.name,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }
}
