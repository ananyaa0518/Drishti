import '../models/child_profile.dart';
import '../models/learning_progress.dart';
import '../models/lesson.dart';
import '../models/quiz_result.dart';
import '../models/subject.dart';

/// Mock dataset used exclusively by mock repository implementations.
/// Presentation screens must never import this file directly.
abstract final class MockData {
  static final ChildProfile defaultChild = ChildProfile(
    id: '11111111-1111-4111-8111-111111111111',
    displayName: 'Aarav',
    age: 8,
    classLevel: 'Class 3',
    preferredLanguage: 'en-IN',
    createdAt: DateTime.utc(2026, 12, 1, 9, 0),
  );

  static const List<Subject> subjects = [
    Subject(
      id: 'sub-math',
      name: 'Mathematics',
      description: 'Explore fractions and numbers with sound and touch.',
      spokenText: 'Mathematics. Explore fractions and numbers with audio games.',
      accessibleText: 'Mathematics: Explore fractions and numbers with sound and touch.',
      iconKey: 'math',
    ),
    Subject(
      id: 'sub-science',
      name: 'Science',
      description: 'Discover the water cycle and everyday nature.',
      spokenText: 'Science. Discover how clouds form and rain falls.',
      accessibleText: 'Science: Discover the water cycle and everyday nature.',
      iconKey: 'science',
    ),
    Subject(
      id: 'sub-hindi',
      name: 'Hindi',
      description: 'Listen to stories and build comprehension.',
      spokenText: 'Hindi. Listen to friendly stories and answer fun questions.',
      accessibleText: 'Hindi: Story listening and comprehension.',
      iconKey: 'hindi',
    ),
    Subject(
      id: 'sub-english',
      name: 'English',
      description: 'Learn everyday words through voice and Braille.',
      spokenText: 'English. Practice new words with voice and Braille.',
      accessibleText: 'English: Vocabulary through voice and Braille.',
      iconKey: 'english',
    ),
  ];

  static const List<Lesson> lessons = [
    Lesson(
      id: 'les-fractions',
      subjectId: 'sub-math',
      title: 'Fractions',
      description: 'Understand halves and quarters by sharing equally.',
      classLevel: 'Class 3',
      language: 'en-IN',
      estimatedMinutes: 10,
      spokenText: 'Fractions. Today we will learn how one whole splits into equal parts.',
      accessibleText: 'Fractions (Class 3, 10 minutes). Understand halves and quarters by sharing equally.',
      tactilePromptSpoken:
          'If you have a square piece of paper, fold it once in the middle to feel two equal halves.',
      tactilePromptAccessible:
          'Optional tactile material: fold a square paper in half to feel two equal parts.',
    ),
    Lesson(
      id: 'les-water-cycle',
      subjectId: 'sub-science',
      title: 'Water Cycle Simulation',
      description: 'Follow a raindrop through evaporation, clouds, and rain.',
      classLevel: 'Class 3',
      language: 'en-IN',
      estimatedMinutes: 12,
      spokenText: 'Water Cycle Simulation. Follow a little raindrop on its big journey.',
      accessibleText: 'Water Cycle Simulation (Class 3, 12 minutes). Evaporation, condensation, and precipitation.',
      tactilePromptSpoken:
          'With a grown-up, feel a cool lid held briefly over warm water to sense water droplets.',
      tactilePromptAccessible:
          'Optional tactile material: warm water bowl and cool lid with adult supervision.',
    ),
    Lesson(
      id: 'les-hindi-story',
      subjectId: 'sub-hindi',
      title: 'Hindi Story & Comprehension',
      description: 'Listen to a short story and recall key ideas.',
      classLevel: 'Class 3',
      language: 'hi-IN',
      estimatedMinutes: 8,
      spokenText: 'Hindi Story. Listen carefully to our story about sharing and kindness.',
      accessibleText: 'Hindi Story & Comprehension (Class 3, 8 minutes).',
    ),
    Lesson(
      id: 'les-english-vocab',
      subjectId: 'sub-english',
      title: 'English Vocabulary',
      description: 'Match describing words with everyday sounds.',
      classLevel: 'Class 3',
      language: 'en-IN',
      estimatedMinutes: 8,
      spokenText: 'English Vocabulary. Let us explore describing words with sounds.',
      accessibleText: 'English Vocabulary (Class 3, 8 minutes).',
    ),
  ];

  static const Map<String, List<QuizQuestion>> quizQuestionsByLesson = {
    'les-water-cycle': [
      QuizQuestion(
        id: 'q-wc-1',
        lessonId: 'les-water-cycle',
        spokenText: 'What happens when the warm sun shines on a puddle?',
        accessibleText: 'Question 1: What happens when the warm sun shines on a puddle?',
        options: ['It evaporates into vapor', 'It turns into rock', 'It becomes salt'],
        correctAnswer: 'It evaporates into vapor',
        hintSpoken: 'Think about steam rising from a warm bowl of water.',
        hintAccessible: 'Hint: Warmth turns liquid water into rising vapor.',
      ),
      QuizQuestion(
        id: 'q-wc-2',
        lessonId: 'les-water-cycle',
        spokenText: 'What forms when water vapor cools high up in the sky?',
        accessibleText: 'Question 2: What forms when water vapor cools high up in the sky?',
        options: ['Clouds', 'Sand', 'Leaves'],
        correctAnswer: 'Clouds',
        hintSpoken: 'Tiny cooled drops group together softly in the sky.',
        hintAccessible: 'Hint: Cooled vapor gathers into droplets in the sky.',
      ),
    ],
    'les-fractions': [
      QuizQuestion(
        id: 'q-fr-1',
        lessonId: 'les-fractions',
        spokenText: 'If you fold one whole sheet into 2 equal parts, each part is called what?',
        accessibleText: 'Question 1: One whole folded into 2 equal parts gives what fraction?',
        options: ['One half', 'One quarter', 'Two wholes'],
        correctAnswer: 'One half',
        hintSpoken: 'Count how many equal pieces you made: two equal pieces mean halves.',
        hintAccessible: 'Hint: 1 out of 2 equal parts is one half.',
      ),
    ],
  };

  static final List<LearningProgress> initialProgress = [
    LearningProgress(
      lessonId: 'les-fractions',
      lessonTitle: 'Fractions',
      completionStatus: 'in_progress',
      totalAttempts: 1,
      lastAccessedAt: DateTime.utc(2026, 12, 18, 15, 30),
    ),
  ];

  static final List<QuizResult> initialQuizResults = [
    QuizResult(
      id: 'qr-1',
      childId: defaultChild.id,
      lessonId: 'les-water-cycle',
      lessonTitle: 'Water Cycle Simulation',
      score: 2,
      totalQuestions: 2,
      completedAt: DateTime.utc(2026, 12, 19, 11, 0),
    ),
  ];
}
