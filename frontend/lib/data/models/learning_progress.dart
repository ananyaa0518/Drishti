/// Structured per-lesson progress model separating started status, learning
/// mode completion, quiz completion, and overall lesson completion.
class LearningProgress {
  const LearningProgress({
    required this.lessonId,
    required this.lessonTitle,
    required this.completionStatus,
    required this.totalAttempts,
    required this.lastAccessedAt,
    this.started = true,
    this.completedModes = const [],
    this.currentLearningMode,
    this.currentSection = 0,
    this.quizCompleted = false,
    this.progressPercentage = 0.0,
  });

  final String lessonId;
  final String lessonTitle;
  final String completionStatus; // not_started | in_progress | completed
  final int totalAttempts;
  final DateTime lastAccessedAt;
  final bool started;
  final List<String> completedModes;
  final String? currentLearningMode;
  final int currentSection;
  final bool quizCompleted;
  final double progressPercentage;

  bool get isCompleted => completionStatus == 'completed';

  LearningProgress copyWith({
    String? lessonId,
    String? lessonTitle,
    String? completionStatus,
    int? totalAttempts,
    DateTime? lastAccessedAt,
    bool? started,
    List<String>? completedModes,
    String? currentLearningMode,
    int? currentSection,
    bool? quizCompleted,
    double? progressPercentage,
  }) {
    return LearningProgress(
      lessonId: lessonId ?? this.lessonId,
      lessonTitle: lessonTitle ?? this.lessonTitle,
      completionStatus: completionStatus ?? this.completionStatus,
      totalAttempts: totalAttempts ?? this.totalAttempts,
      lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
      started: started ?? this.started,
      completedModes: completedModes ?? this.completedModes,
      currentLearningMode: currentLearningMode ?? this.currentLearningMode,
      currentSection: currentSection ?? this.currentSection,
      quizCompleted: quizCompleted ?? this.quizCompleted,
      progressPercentage: progressPercentage ?? this.progressPercentage,
    );
  }

  Map<String, dynamic> toJson() => {
        'lesson_id': lessonId,
        'lesson_title': lessonTitle,
        'completion_status': completionStatus,
        'total_attempts': totalAttempts,
        'last_accessed_at': lastAccessedAt.toUtc().toIso8601String(),
        'started': started,
        'completed_modes': completedModes,
        'current_learning_mode': currentLearningMode,
        'current_section': currentSection,
        'quiz_completed': quizCompleted,
        'progress_percentage': progressPercentage,
      };

  factory LearningProgress.fromJson(Map<String, dynamic> json) =>
      LearningProgress(
        lessonId: json['lesson_id'] as String,
        lessonTitle: json['lesson_title'] as String? ?? json['lesson_id'] as String,
        completionStatus:
            json['completion_status'] as String? ?? 'not_started',
        totalAttempts: (json['total_attempts'] as num?)?.toInt() ?? 1,
        lastAccessedAt: json['last_accessed_at'] != null
            ? DateTime.parse(json['last_accessed_at'] as String).toUtc()
            : DateTime.now().toUtc(),
        started: json['started'] as bool? ?? true,
        completedModes:
            (json['completed_modes'] as List<dynamic>?)?.cast<String>() ??
                const [],
        currentLearningMode: json['current_learning_mode'] as String?,
        currentSection: (json['current_section'] as num?)?.toInt() ?? 0,
        quizCompleted: json['quiz_completed'] as bool? ?? false,
        progressPercentage:
            (json['progress_percentage'] as num?)?.toDouble() ?? 0.0,
      );
}
