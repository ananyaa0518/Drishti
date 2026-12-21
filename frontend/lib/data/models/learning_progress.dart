/// Activity completion progress (kept separate from quiz results).
class LearningProgress {
  const LearningProgress({
    required this.lessonId,
    required this.lessonTitle,
    required this.completionStatus,
    required this.totalAttempts,
    required this.lastAccessedAt,
  });

  final String lessonId;
  final String lessonTitle;
  final String completionStatus; // not_started | in_progress | completed
  final int totalAttempts;
  final DateTime lastAccessedAt;

  bool get isCompleted => completionStatus == 'completed';

  Map<String, dynamic> toJson() => {
        'lesson_id': lessonId,
        'lesson_title': lessonTitle,
        'completion_status': completionStatus,
        'total_attempts': totalAttempts,
        'last_accessed_at': lastAccessedAt.toUtc().toIso8601String(),
      };

  factory LearningProgress.fromJson(Map<String, dynamic> json) =>
      LearningProgress(
        lessonId: json['lesson_id'] as String,
        lessonTitle: json['lesson_title'] as String,
        completionStatus: json['completion_status'] as String,
        totalAttempts: (json['total_attempts'] as num).toInt(),
        lastAccessedAt:
            DateTime.parse(json['last_accessed_at'] as String).toUtc(),
      );
}
