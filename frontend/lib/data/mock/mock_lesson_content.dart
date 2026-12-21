import '../models/lesson_content.dart';

/// Structured mock lesson content isolated from UI screens.
/// Keeps spoken text, accessible text, Braille-compatible text, tactile
/// instructions, and deterministic simulation stages separate.
abstract final class MockLessonContentData {
  static const Map<String, LessonContent> byLessonId = {
    'les-water-cycle': LessonContent(
      lessonId: 'les-water-cycle',
      learningObjectives: [
        'Explain how warm sunlight turns water into vapor.',
        'Describe how cooled vapor forms clouds.',
        'Recognize why heavy drops fall back as rain.',
      ],
      sections: [
        LessonSection(
          id: 'wc-sec-1',
          order: 1,
          title: 'Heating & Evaporation',
          spokenContent:
              'When the warm morning sun shines on a puddle, the water gets warm. Tiny invisible drops float up into the air as water vapor. This is called evaporation.',
          accessibleText:
              'Evaporation: Warm sunlight heats liquid water in puddles, rivers, and lakes. The water changes into water vapor and rises into the air.',
          brailleText: '1. Evaporation: Sun warms water. Water rises as vapor.',
          tactileActivity:
              'Optional: Place your hand gently near a warm cup (with adult help) to feel rising warmth.',
        ),
        LessonSection(
          id: 'wc-sec-2',
          order: 2,
          title: 'Cooling & Condensation',
          spokenContent:
              'High up in the sky, the air is cool. When water vapor cools down, it turns back into tiny water drops that huddle together to form fluffy clouds. That is condensation.',
          accessibleText:
              'Condensation: Cool air high in the sky cools rising water vapor. The vapor turns into tiny liquid droplets that gather to form clouds.',
          brailleText: '2. Condensation: Vapor cools high up. Drops make clouds.',
          tactileActivity:
              'Optional: With a grown-up, feel cool water droplets collecting on the outside of a chilled glass.',
        ),
        LessonSection(
          id: 'wc-sec-3',
          order: 3,
          title: 'Precipitation (Rain)',
          spokenContent:
              'When lots of tiny droplets join together inside a cloud, they become heavy. Gravity pulls them down to the ground as rain. The journey starts again!',
          accessibleText:
              'Precipitation: Droplets in clouds join together and grow heavy. They fall back to Earth as rain, refilling puddles, rivers, and oceans.',
          brailleText: '3. Precipitation: Heavy drops fall as rain.',
          tactileActivity:
              'Optional: Gently tap your fingers on a table to mimic the sound and rhythm of falling raindrops.',
        ),
      ],
      simulationStages: [
        SimulationStage(
          id: 'heating',
          order: 1,
          title: 'Stage 1: Sunlight Warms the Water',
          prompt:
              'The sun shines on a cool puddle of water. What do you predict will happen next?',
          actionLabel: 'Warm the Water',
          outcomeTitle: 'Water Receives Heat',
          outcomeExplanation:
              'The puddle becomes warm. Warm water molecules move faster and prepare to rise into the air.',
          nextStageId: 'evaporation',
          predictions: [
            SimulationPrediction(
              id: 'warm_up',
              label: 'The water will warm up',
              isCorrect: true,
              feedback:
                  'Good prediction! Sunlight gives heat energy to the water.',
            ),
            SimulationPrediction(
              id: 'turn_ice',
              label: 'The water will freeze into ice',
              isCorrect: false,
              feedback:
                  'Not quite. Heat makes water warmer, not colder like ice.',
            ),
          ],
        ),
        SimulationStage(
          id: 'evaporation',
          order: 2,
          title: 'Stage 2: Evaporation',
          prompt:
              'Now the water is warm. What do you predict happens when warm water keeps heating?',
          actionLabel: 'Let Water Evaporate',
          outcomeTitle: 'Evaporation Occurred',
          outcomeExplanation:
              'Liquid water changes into invisible water vapor and rises upward into the sky.',
          nextStageId: 'cooling',
          predictions: [
            SimulationPrediction(
              id: 'rise_vapor',
              label: 'It turns into vapor and rises',
              isCorrect: true,
              feedback:
                  'Yes! Rising vapor is called evaporation.',
            ),
            SimulationPrediction(
              id: 'sink_rock',
              label: 'It turns into a rock',
              isCorrect: false,
              feedback:
                  'Good try! Water stays water—it changes form into rising vapor.',
            ),
          ],
        ),
        SimulationStage(
          id: 'cooling',
          order: 3,
          title: 'Stage 3: Water Vapour Cools',
          prompt:
              'The water vapor reaches cool air high in the sky. What happens when vapor cools?',
          actionLabel: 'Cool the Vapor',
          outcomeTitle: 'Vapor Cooled Down',
          outcomeExplanation:
              'Cool air slows the vapor down, turning it back into tiny liquid water droplets.',
          nextStageId: 'condensation',
          predictions: [
            SimulationPrediction(
              id: 'tiny_drops',
              label: 'It turns into tiny droplets',
              isCorrect: true,
              feedback:
                  'Correct! Cooling turns vapor back into tiny water drops.',
            ),
            SimulationPrediction(
              id: 'disappear_forever',
              label: 'It disappears forever',
              isCorrect: false,
              feedback:
                  'Actually, the water is still there—cooling turns it into droplets.',
            ),
          ],
        ),
        SimulationStage(
          id: 'condensation',
          order: 4,
          title: 'Stage 4: Condensation Forms Clouds',
          prompt:
              'Millions of tiny droplets float close together in the cool sky. What do they form?',
          actionLabel: 'Form a Cloud',
          outcomeTitle: 'Cloud Formed (Condensation)',
          outcomeExplanation:
              'The tiny droplets huddle together to create a cloud. This process is condensation.',
          nextStageId: 'precipitation',
          predictions: [
            SimulationPrediction(
              id: 'clouds',
              label: 'They form clouds',
              isCorrect: true,
              feedback:
                  'Spot on! Tiny droplets group together to make clouds.',
            ),
            SimulationPrediction(
              id: 'leaves',
              label: 'They form tree leaves',
              isCorrect: false,
              feedback:
                  'Not quite. Water droplets in the sky gather into clouds.',
            ),
          ],
        ),
        SimulationStage(
          id: 'precipitation',
          order: 5,
          title: 'Stage 5: Precipitation (Rain)',
          prompt:
              'More droplets join inside the cloud until it becomes very heavy. What happens now?',
          actionLabel: 'Make It Rain',
          outcomeTitle: 'Precipitation Occurred!',
          outcomeExplanation:
              'Heavy water drops fall back to the ground as rain, completing the water cycle!',
          nextStageId: null,
          predictions: [
            SimulationPrediction(
              id: 'falls_rain',
              label: 'Water falls down as rain',
              isCorrect: true,
              feedback:
                  'Wonderful! Heavy drops falling as rain is called precipitation.',
            ),
            SimulationPrediction(
              id: 'flies_space',
              label: 'The drops fly into outer space',
              isCorrect: false,
              feedback:
                  'Close thinking! Gravity pulls heavy drops back down to Earth as rain.',
            ),
          ],
        ),
      ],
    ),
    'les-fractions': LessonContent(
      lessonId: 'les-fractions',
      learningObjectives: [
        'Identify one whole split into 2 equal halves.',
        'Distinguish equal parts from unequal parts.',
      ],
      sections: [
        LessonSection(
          id: 'fr-sec-1',
          order: 1,
          title: 'One Whole and Two Halves',
          spokenContent:
              'Imagine one round roti. If we share it fairly between two friends, we cut it into two equal parts. Each part is one half.',
          accessibleText:
              'One Half: Dividing one whole into 2 equal parts produces two halves (1/2 each).',
          brailleText: '1. One whole cut into 2 equal parts = 1/2 each.',
          tactileActivity:
              'Optional: Fold a square piece of paper once in half and feel both equal sides.',
        ),
      ],
    ),
    'les-hindi-story': LessonContent(
      lessonId: 'les-hindi-story',
      learningObjectives: [
        'Follow the main characters and events.',
        'Recall the moral of the story.',
      ],
      sections: [
        LessonSection(
          id: 'hi-sec-1',
          order: 1,
          title: 'The Kind Sparrow',
          spokenContent:
              'A little sparrow shared seeds with her friends during winter. Together they stayed happy and warm.',
          accessibleText:
              'Story section: A sparrow shared food with her friends, teaching kindness and teamwork.',
          brailleText: '1. Story: Sharing seeds brings joy to everyone.',
        ),
      ],
    ),
    'les-english-vocab': LessonContent(
      lessonId: 'les-english-vocab',
      learningObjectives: [
        'Learn describing words from everyday sounds.',
        'Use new words in short sentences.',
      ],
      sections: [
        LessonSection(
          id: 'en-sec-1',
          order: 1,
          title: 'Describing Words',
          spokenContent:
              'Gentle rain makes a soft sound. Loud thunder makes a booming sound. Words like soft and loud describe what we hear.',
          accessibleText:
              'Describing Words (Adjectives): "Soft" describes gentle rain. "Loud" describes thunder.',
          brailleText: '1. Adjectives: soft rain, loud thunder.',
        ),
      ],
    ),
  };
}
