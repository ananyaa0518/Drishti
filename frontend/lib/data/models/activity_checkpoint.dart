/// Tracks the child's current place in a lesson so they can switch modes
/// or resume the activity using local state.
class ActivityCheckpoint {
  const ActivityCheckpoint({
    required this.lessonId,
    required this.learningMode,
    required this.sectionIndex,
    this.simulationStageId,
    required this.updatedAt,
  });

  final String lessonId;
  final String learningMode; // listen | explore | read_touch
  final int sectionIndex;
  final String? simulationStageId;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'lesson_id': lessonId,
        'learning_mode': learningMode,
        'section_index': sectionIndex,
        'simulation_stage_id': simulationStageId,
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory ActivityCheckpoint.fromJson(Map<String, dynamic> json) =>
      ActivityCheckpoint(
        lessonId: json['lesson_id'] as String,
        learningMode: json['learning_mode'] as String,
        sectionIndex: (json['section_index'] as num).toInt(),
        simulationStageId: json['simulation_stage_id'] as String?,
        updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
      );
}
