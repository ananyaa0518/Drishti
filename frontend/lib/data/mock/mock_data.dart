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
      id: 'sub-science',
      name: 'Science',
      description: 'Discover the water cycle and everyday nature.',
      spokenText: 'Science. Discover how clouds form and rain falls.',
      accessibleText:
          'Science: Discover the water cycle and everyday nature. 1 lesson available.',
      iconKey: 'science',
      lessonCount: 1,
      displayOrder: 1,
    ),
    Subject(
      id: 'sub-math',
      name: 'Mathematics',
      description: 'Explore fractions and numbers with sound and touch.',
      spokenText: 'Mathematics. Explore fractions and numbers with audio games.',
      accessibleText:
          'Mathematics: Explore fractions and numbers with sound and touch. 1 lesson available.',
      iconKey: 'math',
      lessonCount: 1,
      displayOrder: 2,
    ),
    Subject(
      id: 'sub-hindi',
      name: 'Hindi',
      description: 'Listen to stories and build comprehension.',
      spokenText: 'Hindi. Listen to friendly stories and answer fun questions.',
      accessibleText:
          'Hindi: Story listening and comprehension. 1 lesson available.',
      iconKey: 'hindi',
      lessonCount: 1,
      displayOrder: 3,
    ),
    Subject(
      id: 'sub-english',
      name: 'English',
      description: 'Learn everyday words and sentences through voice and Braille.',
      spokenText: 'English. Practice new words and sentences with voice and Braille.',
      accessibleText:
          'English: Vocabulary and sentences through voice and Braille. 1 lesson available.',
      iconKey: 'english',
      lessonCount: 1,
      displayOrder: 4,
    ),
  ];

  static const List<Lesson> lessons = [
    Lesson(
      id: 'les-water-cycle',
      subjectId: 'sub-science',
      title: 'Water Cycle',
      description: 'Follow a raindrop through evaporation, clouds, and rain.',
      classLevel: 'Class 3',
      language: 'en-IN',
      estimatedMinutes: 12,
      spokenText:
          'Water Cycle. Follow a little raindrop as warm sunlight turns it into vapor, clouds, and rain.',
      accessibleText:
          'Water Cycle (Class 3, 12 minutes). Evaporation, condensation, and precipitation.',
      learningObjectives: [
        'Explain how warm sunlight turns water into vapor.',
        'Describe how cooled vapor forms clouds.',
        'Recognize why heavy drops fall back as rain.',
      ],
      completionStatus: 'not_started',
      displayOrder: 1,
      supportedLanguages: ['en-IN', 'hi-IN'],
      tactilePromptSpoken:
          'Optional: with a grown-up, feel a cool lid held briefly over warm water to sense water droplets. You can skip this and still learn the whole lesson.',
      tactilePromptAccessible:
          'Optional tactile material: warm water bowl and cool lid with adult supervision. Not required to continue.',
    ),
    Lesson(
      id: 'les-fractions',
      subjectId: 'sub-math',
      title: 'Fractions',
      description: 'Understand halves and quarters by sharing equally.',
      classLevel: 'Class 3',
      language: 'en-IN',
      estimatedMinutes: 10,
      spokenText:
          'Fractions. Today we will learn how one whole splits into equal parts.',
      accessibleText:
          'Fractions (Class 3, 10 minutes). Understand halves and quarters by sharing equally.',
      learningObjectives: [
        'Identify one whole split into 2 equal halves.',
        'Distinguish equal parts from unequal parts.',
        'Practice sharing items fairly using simple fractions.',
      ],
      completionStatus: 'in_progress',
      displayOrder: 1,
      supportedLanguages: ['en-IN', 'hi-IN'],
      tactilePromptSpoken:
          'Optional: fold a square sheet of paper once in the middle to feel two equal halves. You may skip this anytime.',
      tactilePromptAccessible:
          'Optional tactile material: a square paper folded in half to feel two equal parts. Not required to continue.',
    ),
    Lesson(
      id: 'les-hindi-story',
      subjectId: 'sub-hindi',
      title: 'Story Comprehension',
      description: 'Listen to a short Hindi story and recall key ideas.',
      classLevel: 'Class 3',
      language: 'hi-IN',
      estimatedMinutes: 8,
      spokenText:
          'Story Comprehension. Listen carefully to our Hindi story about sharing and kindness.',
      accessibleText:
          'Story Comprehension (Class 3, 8 minutes). Listen to a Hindi story and answer questions.',
      learningObjectives: [
        'Follow the main characters and events in the story.',
        'Recall what happened at the beginning, middle, and end.',
        'Share the moral of the story in your own words.',
      ],
      completionStatus: 'not_started',
      displayOrder: 1,
      supportedLanguages: ['hi-IN', 'en-IN'],
    ),
    Lesson(
      id: 'les-english-vocab',
      subjectId: 'sub-english',
      title: 'Vocabulary and Sentences',
      description: 'Match describing words with everyday sounds and short sentences.',
      classLevel: 'Class 3',
      language: 'en-IN',
      estimatedMinutes: 8,
      spokenText:
          'Vocabulary and Sentences. Let us explore describing words and build simple sentences.',
      accessibleText:
          'Vocabulary and Sentences (Class 3, 8 minutes). Practice everyday English words and sentences.',
      learningObjectives: [
        'Recognize new describing words from sound clues.',
        'Use each new word inside a short spoken sentence.',
        'Review key words with TalkBack or Braille reading.',
      ],
      completionStatus: 'not_started',
      displayOrder: 1,
      supportedLanguages: ['en-IN', 'hi-IN'],
    ),
  ];

  static const Map<String, List<QuizQuestion>> quizQuestionsByLesson = {
    'les-water-cycle': [
      QuizQuestion(
        id: 'q-wc-1',
        lessonId: 'les-water-cycle',
        spokenText: 'What happens when the warm sun shines on a puddle?',
        accessibleText:
            'Question 1: What happens when the warm sun shines on a puddle?',
        options: ['It evaporates into vapor', 'It turns into rock', 'It becomes salt'],
        correctAnswer: 'It evaporates into vapor',
        hintSpoken: 'Think about steam rising from a warm bowl of water.',
        hintAccessible: 'Hint: Warmth turns liquid water into rising vapor.',
      ),
      QuizQuestion(
        id: 'q-wc-2',
        lessonId: 'les-water-cycle',
        spokenText: 'What forms when water vapor cools high up in the sky?',
        accessibleText:
            'Question 2: What forms when water vapor cools high up in the sky?',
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
        spokenText:
            'If you fold one whole sheet into 2 equal parts, each part is called what?',
        accessibleText:
            'Question 1: One whole folded into 2 equal parts gives what fraction?',
        options: ['One half', 'One quarter', 'Two wholes'],
        correctAnswer: 'One half',
        hintSpoken:
            'Count how many equal pieces you made: two equal pieces mean halves.',
        hintAccessible: 'Hint: 1 out of 2 equal parts is one half.',
      ),
    ],
  };

  static final List<LearningProgress> initialProgress = [];

  static final List<QuizResult> initialQuizResults = [];
}
