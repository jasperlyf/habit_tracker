import 'dart:convert';

class RoutineModel {
  RoutineModel({
    required this.id,
    required this.name,
    this.description,
    required this.createdAt,
    this.activities = const [],
  });

  final String id;
  String name;
  String? description;
  DateTime createdAt;
  List<Map<String, dynamic>> activities;

  RoutineModel copyWith({
    String? id,
    String? name,
    String? description,
    DateTime? createdAt,
    List<Map<String, dynamic>>? activities,
  }) {
    return RoutineModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      activities: activities ?? this.activities,
    );
  }

  factory RoutineModel.fromJson(Map<String, dynamic> json) => RoutineModel(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        activities: (json['activities'] as List<dynamic>?)
                ?.whereType<Map<String, dynamic>>()
                .toList() ??
            const [],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'createdAt': createdAt.toIso8601String(),
        'activities': activities.map((a) => Map<String, dynamic>.from(a)).toList(),
      };

  static List<RoutineModel> listFromJson(String jsonStr) {
    final list = json.decode(jsonStr) as List<dynamic>;
    return list
        .map((e) => RoutineModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static String listToJson(List<RoutineModel> list) =>
      json.encode(list.map((e) => e.toJson()).toList());
}
