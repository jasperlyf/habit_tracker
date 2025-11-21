import 'dart:convert';

class RoutineModel {
  RoutineModel({
    required this.id,
    required this.name,
    this.description,
    required this.createdAt,
  });

  final int id;
  String name;
  String? description;
  DateTime createdAt;

  factory RoutineModel.fromJson(Map<String, dynamic> json) => RoutineModel(
    id: json['id'] as int,
    name: json['name'] as String,
    description: json['description'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'createdAt': createdAt.toIso8601String(),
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
