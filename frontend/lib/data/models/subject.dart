/// Curriculum subject model with separate spoken and accessible text.
class Subject {
  const Subject({
    required this.id,
    required this.name,
    required this.description,
    required this.spokenText,
    required this.accessibleText,
    required this.iconKey,
  });

  final String id;
  final String name;
  final String description;
  final String spokenText;
  final String accessibleText;
  final String iconKey;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'spoken_text': spokenText,
        'accessible_text': accessibleText,
        'icon_key': iconKey,
      };

  factory Subject.fromJson(Map<String, dynamic> json) => Subject(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String,
        spokenText: json['spoken_text'] as String,
        accessibleText: json['accessible_text'] as String,
        iconKey: json['icon_key'] as String? ?? 'book',
      );
}
