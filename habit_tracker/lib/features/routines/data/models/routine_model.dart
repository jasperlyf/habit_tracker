import 'dart:convert';

class RoutineActivity {
  RoutineActivity({
    required this.id,
    required this.title,
    this.minutes = 5,
  });

  final int id;
  final String title;
  final int minutes;

  factory RoutineActivity.fromJson(Map<String, dynamic> json) =>
      RoutineActivity(
        id: json['id'] as int,
        title: json['title'] as String,
        minutes: (json['minutes'] ?? 5) as int,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'minutes': minutes,
      };
}

class RoutineModel {
  RoutineModel({
    required this.id,
    required this.name,
    this.description,
    required this.createdAt,
    this.activities = const [],
  });

  final int id;
  String name;
  String? description;
  DateTime createdAt;
  List<RoutineActivity> activities;

  RoutineModel copyWith({
    int? id,
    String? name,
    String? description,
    DateTime? createdAt,
    List<RoutineActivity>? activities,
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
        id: json['id'] as int,
        name: json['name'] as String,
        description: json['description'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        activities: (json['activities'] as List<dynamic>?)
                ?.map((e) =>
                    RoutineActivity.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'createdAt': createdAt.toIso8601String(),
        'activities': activities.map((a) => a.toJson()).toList(),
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
