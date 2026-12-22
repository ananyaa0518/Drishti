import '../../core/constants/app_constants.dart';
import 'tutor_models.dart';

/// Contract for Drishti's tutoring engine.
/// Phase 2 uses [MockTutorService]; a backend-powered implementation can
/// replace this later without changing UI screens.
abstract class TutorService {
  List<String> getSuggestedQuestions({
    String? lessonId,
    String language = AppConstants.languageEnglish,
  });

  Future<TutorReply> ask({
    required String question,
    String? lessonId,
    String language = AppConstants.languageEnglish,
  });
}

class _TutorEntry {
  const _TutorEntry({
    required this.keywords,
    required this.enQuestion,
    required this.hiQuestion,
    required this.enAnswer,
    required this.hiAnswer,
  });

  final List<String> keywords;
  final String enQuestion;
  final String hiQuestion;
  final String enAnswer;
  final String hiAnswer;
}

/// Local deterministic mock tutor with bilingual (en-IN / hi-IN) explanations
/// for Science (Water Cycle), Mathematics (Fractions), Hindi (Story), and
/// English (Vocabulary).
class MockTutorService implements TutorService {
  static const Map<String, List<_TutorEntry>> _entriesByLesson = {
    'les-water-cycle': [
      _TutorEntry(
        keywords: ['evaporat', 'vapor', 'vapour', 'वाष्पीकरण', 'भाप'],
        enQuestion: 'What is evaporation?',
        hiQuestion: 'वाष्पीकरण क्या है?',
        enAnswer:
            'Evaporation happens when the warm sun heats water and turns it into invisible vapor that floats up into the sky.',
        hiAnswer:
            'जब सूरज की गर्मी पानी को गर्म करती है, तो वह भाप बनकर हवा में ऊपर उड़ जाता है। इसे वाष्पीकरण कहते हैं।',
      ),
      _TutorEntry(
        keywords: ['cloud', 'condens', 'बादल', 'संघनन'],
        enQuestion: 'How are clouds formed?',
        hiQuestion: 'बादल कैसे बनते हैं?',
        enAnswer:
            'When rising water vapor cools high up in the sky, it turns back into tiny drops that huddle together to form clouds.',
        hiAnswer:
            'जब पानी की भाप आसमान में ठंडी होती है, तो वह छोटी-छोटी बूँदों में बदलकर बादल बना लेती है।',
      ),
      _TutorEntry(
        keywords: ['rain', 'precipit', 'बारिश', 'वर्षा'],
        enQuestion: 'Why does it rain?',
        hiQuestion: 'बारिश क्यों होती है?',
        enAnswer:
            'Inside a cloud, tiny water drops join together and get heavy. Gravity pulls the heavy drops down as rain!',
        hiAnswer:
            'बादल के अंदर छोटी बूँदें मिलकर भारी हो जाती हैं और फिर बारिश बनकर नीचे धरती पर गिरती हैं।',
      ),
      _TutorEntry(
        keywords: ['where', 'go', 'puddle', 'river', 'कहाँ', 'जाता'],
        enQuestion: 'Where does rainwater go?',
        hiQuestion: 'बारिश का पानी कहाँ जाता है?',
        enAnswer:
            'Rainwater flows into puddles, rivers, ponds, and soil. Later, the sun warms it up and the water cycle starts again!',
        hiAnswer:
            'बारिश का पानी तालाब, नदी, मिट्टी और गड्ढों में चला जाता है। फिर धूप से गर्म होकर चक्र दोबारा शुरू होता है।',
      ),
    ],
    'les-fractions': [
      _TutorEntry(
        keywords: ['what is a fraction', 'fraction', 'भिन्न'],
        enQuestion: 'What is a fraction?',
        hiQuestion: 'भिन्न क्या होती है?',
        enAnswer:
            'A fraction shows equal parts of one whole thing—like sharing a roti fairly with your friends.',
        hiAnswer:
            'भिन्न किसी एक पूरी चीज़ के बराबर हिस्सों को बताती है, जैसे रोटी को दोस्तों में बराबर बाँटना।',
      ),
      _TutorEntry(
        keywords: ['half', 'one half', '1/2', 'आधा'],
        enQuestion: 'What is one half?',
        hiQuestion: 'आधा क्या होता है?',
        enAnswer:
            'When you divide one whole thing into 2 equal parts, each single part is called one half.',
        hiAnswer:
            'जब हम एक पूरी चीज़ को 2 बराबर भागों में बाँटते हैं, तो हर एक भाग आधा कहलाता है।',
      ),
      _TutorEntry(
        keywords: ['four', 'quarter', '1/4', 'चार', 'चौथाई'],
        enQuestion: 'What happens when we divide something into four equal parts?',
        hiQuestion: 'किसी चीज़ को चार बराबर भागों में बाँटने पर क्या होता है?',
        enAnswer:
            'Each equal part is called one quarter, written as one out of four (1/4).',
        hiAnswer:
            'हर बराबर भाग को एक चौथाई (1/4) कहते हैं।',
      ),
    ],
    'les-hindi-story': [
      _TutorEntry(
        keywords: ['character', 'who', 'main', 'पात्र', 'कौन'],
        enQuestion: 'Who is the main character?',
        hiQuestion: 'मुख्य पात्र कौन है?',
        enAnswer:
            'The main character is the kind little sparrow who cares about her friends.',
        hiAnswer:
            'इस कहानी की मुख्य पात्र एक दयालु छोटी चिड़िया है जो अपने दोस्तों की मदद करती है।',
      ),
      _TutorEntry(
        keywords: ['happen', 'story', 'क्या हुआ'],
        enQuestion: 'What happened in the story?',
        hiQuestion: 'कहानी में क्या हुआ?',
        enAnswer:
            'During winter, the sparrow shared her seeds with her friends so everyone stayed happy and strong.',
        hiAnswer:
            'सर्दी के मौसम में चिड़िया ने अपने दोस्तों के साथ दाने बाँटे और सब मिलकर खुश रहे।',
      ),
      _TutorEntry(
        keywords: ['learn', 'moral', 'lesson', 'सीख'],
        enQuestion: 'What can we learn from the story?',
        hiQuestion: 'हम कहानी से क्या सीखते हैं?',
        enAnswer:
            'We learn that sharing and kindness make everyone happier together.',
        hiAnswer:
            'हम सीखते हैं कि बाँटना और दयालु होना सबको खुश रखता है।',
      ),
    ],
    'les-english-vocab': [
      _TutorEntry(
        keywords: ['mean', 'meaning', 'अर्थ', 'मतलब'],
        enQuestion: 'What does this word mean?',
        hiQuestion: 'इस शब्द का क्या अर्थ है?',
        enAnswer:
            'A describing word tells us how something sounds, feels, or acts—for example, "gentle" means soft and calm.',
        hiAnswer:
            'विशेषण शब्द बताते हैं कि कोई चीज़ कैसी है—जैसे "gentle" का मतलब है कोमल और शांत।',
      ),
      _TutorEntry(
        keywords: ['sentence', 'example', 'वाक्य'],
        enQuestion: 'Can you use this word in a sentence?',
        hiQuestion: 'क्या आप इस शब्द का वाक्य में प्रयोग कर सकते हैं?',
        enAnswer:
            'Sure! "The gentle rain made a soft tapping sound on the window."',
        hiAnswer:
            'ज़रूर! "हल्की (gentle) बारिश ने खिड़की पर धीमी आवाज़ की।"',
      ),
      _TutorEntry(
        keywords: ['simpler', 'easy', 'simple', 'सरल', 'आसान'],
        enQuestion: 'Can you explain it in simpler words?',
        hiQuestion: 'क्या आप इसे आसान शब्दों में समझा सकते हैं?',
        enAnswer:
            'Of course! "Gentle" just means soft, quiet, and kind—not loud or rough.',
        hiAnswer:
            'बिल्कुल! "Gentle" का आसान मतलब है मुलायम, धीमा और प्यारा।',
      ),
    ],
  };

  @override
  List<String> getSuggestedQuestions({
    String? lessonId,
    String language = AppConstants.languageEnglish,
  }) {
    final entries = _entriesByLesson[lessonId] ??
        _entriesByLesson['les-water-cycle']!;
    final isHindi = language == AppConstants.languageHindi;
    return entries.map((e) => isHindi ? e.hiQuestion : e.enQuestion).toList();
  }

  @override
  Future<TutorReply> ask({
    required String question,
    String? lessonId,
    String language = AppConstants.languageEnglish,
  }) async {
    final normalized = question.trim().toLowerCase();
    final isHindi = language == AppConstants.languageHindi;
    final entries = _entriesByLesson[lessonId] ??
        _entriesByLesson['les-water-cycle']!;

    for (final entry in entries) {
      final matchesKeyword =
          entry.keywords.any((kw) => normalized.contains(kw.toLowerCase()));
      final matchesExact =
          normalized == entry.enQuestion.toLowerCase() ||
          normalized == entry.hiQuestion.toLowerCase();
      if (matchesKeyword || matchesExact) {
        final answer = isHindi ? entry.hiAnswer : entry.enAnswer;
        return TutorReply(
          spokenText: answer,
          accessibleText: answer,
          language: language,
          matched: true,
        );
      }
    }

    final fallback = isHindi
        ? 'अच्छा सवाल है! अभी मेरे पास इसका सीधा उत्तर नहीं है। आप नीचे दिए गए सुझावित प्रश्नों में से कोई एक पूछ सकते हैं।'
        : 'That is a thoughtful question! I do not have a saved mock answer for that yet. Try picking one of the suggested questions below, or ask about the current lesson.';
    return TutorReply(
      spokenText: fallback,
      accessibleText: fallback,
      language: language,
      matched: false,
    );
  }
}
