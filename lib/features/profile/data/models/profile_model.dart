import 'package:flutter/material.dart';

class ProfileModel {
  final String id;
  final String? name;
  final String? email;
  final String? identityStatement;
  final List<String> traits;
  final int masteryTarget;
  final DateTime? defaultStartTime;
  final DateTime? defaultEndTime;
  final DateTime updatedAt;
  final ThemeMode? themeMode;

  const ProfileModel({
    required this.id,
    this.name,
    this.email,
    this.identityStatement,
    this.traits = const [],
    this.masteryTarget = 21,
    this.defaultStartTime,
    this.defaultEndTime,
    required this.updatedAt,
    this.themeMode,
  });

  factory ProfileModel.fromMap(Map<String, dynamic> map) {
    return ProfileModel(
      id: map['id'].toString(),
      name: map['name'] as String?,
      email: map['email'] as String?,
      identityStatement: map['identity_statement'] as String?,
      traits:
          (map['traits'] as List<dynamic>?)?.whereType<String>().toList(
            growable: false,
          ) ??
          const [],
      masteryTarget: map['mastery_target'] as int? ?? 21,
      defaultStartTime: _parseTime(map['default_start_time']),
      defaultEndTime: _parseTime(map['default_end_time']),
      themeMode: _themeModeFromString(map['theme_mode'] as String?),
      updatedAt: DateTime.parse(
        (map['updated_at'] ??
                map['updatedAt'] ??
                DateTime.now().toIso8601String())
            .toString(),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'identity_statement': identityStatement,
      'traits': traits,
      'mastery_target': masteryTarget,
      'default_start_time': defaultStartTime?.toIso8601String(),
      'default_end_time': defaultEndTime?.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'theme_mode': themeMode?.name,
    };
  }

  static DateTime? _parseTime(dynamic raw) {
    if (raw == null) return null;
    try {
      return DateTime.parse(raw.toString());
    } catch (_) {
      return null;
    }
  }

  static ThemeMode? _themeModeFromString(String? value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return null;
    }
  }
}
