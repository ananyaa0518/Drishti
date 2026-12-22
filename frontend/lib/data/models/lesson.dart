/// Core learning modes in Drishti.
enum LearningMode {
  listen('listen', 'Listen', 'Spoken story and guided explanation'),
  explore('explore', 'Explore', 'Interactive choices with sound effects'),
  readTouch('read_touch', 'Read & Touch', 'Braille cards and tactile guidance');

  const LearningMode(this.apiValue, this.label, this.description);
  final String apiValue;
  final String label;
  final String description;

  static LearningMode fromApiValue(String value) {
    return LearningMode.values.firstWhere(
      (mode) => mode.apiValue == value,
      orElse: () => LearningMode.listen,
    );
  }
}

/// Lesson model aligned with the Drishti API contract and F3 requirements.
class Lesson {
  const Lesson({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.description,
    required this.classLevel,
    required this.language,
    required this.estimatedMinutes,
    required this.spokenText,
    required this.accessibleText,
    this.learningObjectives = const [],
    this.completionStatus = 'not_started',
    this.displayOrder = 0,
    this.supportedLanguages = const ['en-IN', 'hi-IN'],
    this.tactilePromptSpoken,
    this.tactilePromptAccessible,
    this.availableModes = const [
      LearningMode.listen,
      LearningMode.explore,
      LearningMode.readTouch,
    ],
  });

  final String id;
  final String subjectId;
  final String title;
  final String description;
  final String classLevel;
  final String language;
  final int estimatedMinutes;
  final String spokenText;
  final String accessibleText;
  final List<String> learningObjectives;
  final String completionStatus; // not_started | in_progress | completed
  final int displayOrder;
  final List<String> supportedLanguages;
  final String? tactilePromptSpoken;
  final String? tactilePromptAccessible;
  final List<LearningMode> availableModes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'subject_id': subjectId,
        'title': title,
        'description': description,
        'class_level': classLevel,
        'language': language,
        'estimated_minutes': estimatedMinutes,
        'spoken_text': spokenText,
        'accessible_text': accessibleText,
        'learning_objectives': learningObjectives,
        'completion_status': completionStatus,
        'display_order': displayOrder,
        'supported_languages': supportedLanguages,
        'tactile_prompt_spoken': tactilePromptSpoken,
        'tactile_prompt_accessible': tactilePromptAccessible,
        'available_modes': availableModes.map((m) => m.apiValue).toList(),
      };

  factory Lesson.fromJson(Map<String, dynamic> json) => Lesson(
        id: json['id'] as String,
        subjectId: json['subject_id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        classLevel: json['class_level'] as String,
        language: json['language'] as String,
        estimatedMinutes: (json['estimated_minutes'] as num?)?.toInt() ?? 10,
        spokenText: json['spoken_text'] as String,
        accessibleText: json['accessible_text'] as String,
        learningObjectives:
            (json['learning_objectives'] as List<dynamic>?)?.cast<String>() ??
                const [],
        completionStatus:
            json['completion_status'] as String? ?? 'not_started',
        displayOrder: (json['display_order'] as num?)?.toInt() ?? 0,
        supportedLanguages:
            (json['supported_languages'] as List<dynamic>?)?.cast<String>() ??
                const ['en-IN', 'hi-IN'],
        tactilePromptSpoken: json['tactile_prompt_spoken'] as String?,
        tactilePromptAccessible: json['tactile_prompt_accessible'] as String?,
        availableModes: (json['available_modes'] as List<dynamic>?)
                ?.map((e) => LearningMode.fromApiValue(e as String))
                .toList() ??
            const [
              LearningMode.listen,
              LearningMode.explore,
              LearningMode.readTouch,
            ],
      );
}
