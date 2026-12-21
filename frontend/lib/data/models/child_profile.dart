/// Minimal child profile aligned with ChildProfile in the Drishti ER diagram.
class ChildProfile {
  const ChildProfile({
    required this.id,
    required this.displayName,
    required this.age,
    required this.classLevel,
    required this.preferredLanguage,
    required this.createdAt,
  });

  final String id;
  final String displayName;
  final int age;
  final String classLevel;
  final String preferredLanguage;
  final DateTime createdAt;

  ChildProfile copyWith({
    String? id,
    String? displayName,
    int? age,
    String? classLevel,
    String? preferredLanguage,
    DateTime? createdAt,
  }) {
    return ChildProfile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      age: age ?? this.age,
      classLevel: classLevel ?? this.classLevel,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'display_name': displayName,
        'age': age,
        'class_level': classLevel,
        'preferred_language': preferredLanguage,
        'created_at': createdAt.toUtc().toIso8601String(),
      };

  factory ChildProfile.fromJson(Map<String, dynamic> json) => ChildProfile(
        id: json['id'] as String,
        displayName: json['display_name'] as String,
        age: (json['age'] as num).toInt(),
        classLevel: json['class_level'] as String,
        preferredLanguage: json['preferred_language'] as String,
        createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
      );
}
