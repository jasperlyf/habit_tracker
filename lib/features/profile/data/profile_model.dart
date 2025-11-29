class ProfileModel {
  final String id;
  final String? email;
  final String? identityStatement;
  final List<String> traits;
  final int masteryTarget;
  final DateTime updatedAt;

  const ProfileModel({
    required this.id,
    this.email,
    this.identityStatement,
    this.traits = const [],
    this.masteryTarget = 21,
    required this.updatedAt,
  });

  factory ProfileModel.fromMap(Map<String, dynamic> map) {
    return ProfileModel(
      id: map['id'].toString(),
      email: map['email'] as String?,
      identityStatement: map['identity_statement'] as String?,
      traits: (map['traits'] as List<dynamic>?)
              ?.whereType<String>()
              .toList(growable: false) ??
          const [],
      masteryTarget: map['mastery_target'] as int? ?? 21,
      updatedAt: DateTime.parse(
        (map['updated_at'] ?? map['updatedAt'] ?? DateTime.now().toIso8601String())
            .toString(),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'identity_statement': identityStatement,
      'traits': traits,
      'mastery_target': masteryTarget,
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
