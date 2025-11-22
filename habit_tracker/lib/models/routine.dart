class Routine {
  final String id;
  final String userId;
  final String title;
  final String? description;
  final String? icon;
  final DateTime createdAt;

  Routine({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    this.icon,
    required this.createdAt,
  });

  factory Routine.fromMap(Map<String, dynamic> map) {
    return Routine(
      id: map['id'],
      userId: map['user_id'],
      title: map['title'],
      description: map['description'],
      icon: map['icon'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'description': description,
      'icon': icon,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
