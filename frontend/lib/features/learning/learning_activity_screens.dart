import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/activity_checkpoint.dart';
import '../../data/models/lesson_content.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';
import '../tutor/tutor_models.dart';
import 'simulation_engine.dart';

/// A. LISTEN MODE
/// Sectioned content with simulated playback controls (clearly labeled as mock
/// playback rather than real speech synthesis), replay, previous/next section,
/// playback speed selection, progress, and checkpoint save/resume.
class ListenModeScreen extends StatefulWidget {
  const ListenModeScreen({super.key, required this.lessonId});
  final String lessonId;

  @override
  State<ListenModeScreen> createState() => _ListenModeScreenState();
}

class _ListenModeScreenState extends State<ListenModeScreen> {
  LessonContent? _content;
  bool _loading = true;
  int _sectionIndex = 0;
  bool _isPlaying = false;
  bool _hasStarted = false;
  double _playbackSpeed = 1.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) _load();
  }

  Future<void> _load() async {
    final controller = DrishtiScope.of(context);
    final content =
        await controller.curriculumRepository.getLessonContent(widget.lessonId);
    final checkpoint =
        await controller.progressRepository.getCheckpoint(widget.lessonId);
    if (!mounted) return;
    setState(() {
      _content = content;
      _playbackSpeed = controller.accessibility.speechSpeed;
      if (checkpoint != null &&
          checkpoint.learningMode == 'listen' &&
          content != null &&
          checkpoint.sectionIndex < content.sections.length) {
        _sectionIndex = checkpoint.sectionIndex;
      }
      _loading = false;
    });
  }

  Future<void> _saveCheckpoint() async {
    final controller = DrishtiScope.of(context);
    await controller.progressRepository.saveCheckpoint(
      ActivityCheckpoint(
        lessonId: widget.lessonId,
        learningMode: 'listen',
        sectionIndex: _sectionIndex,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  Future<void> _togglePlayback(LessonSection section) async {
    final audio = DrishtiScope.of(context).audioService;
    if (_isPlaying) {
      await audio.stop();
      setState(() => _isPlaying = false);
    } else {
      await audio.playSpokenText(section.spokenContent);
      setState(() {
        _isPlaying = true;
        _hasStarted = true;
      });
    }
    await _saveCheckpoint();
  }

  Future<void> _replay(LessonSection section) async {
    await DrishtiScope.of(context).audioService.playSpokenText(
          section.spokenContent,
        );
    setState(() {
      _isPlaying = true;
      _hasStarted = true;
    });
    await _saveCheckpoint();
  }

  Future<void> _goToSection(int index) async {
    final controller = DrishtiScope.of(context);
    await controller.audioService.stop();
    setState(() {
      _sectionIndex = index;
      _isPlaying = false;
      _hasStarted = false;
    });
    await _saveCheckpoint();
    final total = _content?.sections.length ?? 0;
    if (total > 0 && index + 1 >= total) {
      await controller.progressRepository.recordModeCompleted(
        lessonId: widget.lessonId,
        lessonTitle: widget.lessonId,
        learningMode: 'listen',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const AccessiblePageScaffold(
        title: 'Listen Mode',
        body: LoadingState(message: 'Loading audio sections...'),
      );
    }

    final sections = _content?.sections ?? const [];
    if (sections.isEmpty) {
      return AccessiblePageScaffold(
        title: 'Listen Mode',
        body: EmptyState(
          title: 'No Audio Sections Yet',
          message: 'No sections are available for this lesson yet.',
          actionLabel: 'Back to Modes',
          onAction: () => context.pop(),
        ),
      );
    }

    final section = sections[_sectionIndex];
    final textTheme = Theme.of(context).textTheme;
    final statusLabel = _isPlaying
        ? 'Playing (simulated mock audio)'
        : (_hasStarted ? 'Paused (simulated mock audio)' : 'Ready to play');

    return AccessiblePageScaffold(
      title: 'Listen Mode',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DrishtiProgressIndicator(
            label: 'Section ${_sectionIndex + 1} of ${sections.length}',
            value: (_sectionIndex + 1) / sections.length,
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Semantics(
            header: true,
            child: Text(section.title, style: textTheme.headlineSmall),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      'Playback status: $statusLabel',
                      style: textTheme.labelMedium,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceSm),
                  Text(section.spokenContent, style: textTheme.bodyLarge),
                  const SizedBox(height: AppConstants.spaceXs),
                  Text(
                    'Note: Mock prototype uses simulated playback (no real speech synthesis connected).',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AccessibleButton(
            label: _isPlaying ? 'Pause' : (_hasStarted ? 'Resume' : 'Play'),
            icon: _isPlaying ? Icons.pause : Icons.play_arrow,
            onPressed: () => _togglePlayback(section),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: 'Replay Section',
            icon: Icons.replay,
            outlined: true,
            onPressed: () => _replay(section),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Text('Playback Speed', style: textTheme.titleMedium),
          const SizedBox(height: AppConstants.spaceXs),
          Wrap(
            spacing: AppConstants.spaceSm,
            children: [0.75, 1.0, 1.25].map((speed) {
              final selected = (_playbackSpeed - speed).abs() < 0.01;
              return ChoiceChip(
                label: Text('${speed}x'),
                selected: selected,
                onSelected: (_) => setState(() => _playbackSpeed = speed),
              );
            }).toList(),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          Row(
            children: [
              Expanded(
                child: AccessibleButton(
                  label: 'Previous',
                  icon: Icons.chevron_left,
                  outlined: true,
                  onPressed: _sectionIndex > 0
                      ? () => _goToSection(_sectionIndex - 1)
                      : null,
                ),
              ),
              const SizedBox(width: AppConstants.spaceSm),
              Expanded(
                child: AccessibleButton(
                  label: 'Next',
                  icon: Icons.chevron_right,
                  onPressed: _sectionIndex + 1 < sections.length
                      ? () => _goToSection(_sectionIndex + 1)
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AccessibleButton(
            label: 'Ask AI Tutor',
            icon: Icons.record_voice_over,
            outlined: true,
            onPressed: () => context.pushNamed(
              'tutor',
              extra: TutorContext(
                lessonId: widget.lessonId,
                learningMode: 'listen',
                sectionIndex: _sectionIndex,
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: 'Return to Mode Selection',
            icon: Icons.grid_view,
            outlined: true,
            onPressed: () async {
              await _saveCheckpoint();
              if (!context.mounted) return;
              context.goNamed(
                'learningMode',
                pathParameters: {'lessonId': widget.lessonId},
              );
            },
          ),
        ],
      ),
    );
  }
}

/// B. EXPLORE MODE
/// Deterministic local simulation activity (Water Cycle example) using
/// accessible buttons only (no drag-and-drop or visual gestures required).
class ExploreModeScreen extends StatefulWidget {
  const ExploreModeScreen({super.key, required this.lessonId});
  final String lessonId;

  @override
  State<ExploreModeScreen> createState() => _ExploreModeScreenState();
}

class _ExploreModeScreenState extends State<ExploreModeScreen> {
  SimulationEngine? _engine;
  bool _loading = true;
  String? _feedbackText;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) _load();
  }

  Future<void> _load() async {
    final controller = DrishtiScope.of(context);
    final content =
        await controller.curriculumRepository.getLessonContent(widget.lessonId);
    final checkpoint =
        await controller.progressRepository.getCheckpoint(widget.lessonId);
    if (!mounted) return;
    final stages = content?.simulationStages ?? const [];
    setState(() {
      if (stages.isNotEmpty) {
        _engine = SimulationEngine(
          stages: stages,
          initialStageId: checkpoint?.learningMode == 'explore'
              ? checkpoint?.simulationStageId
              : null,
        );
      }
      _loading = false;
    });
  }

  Future<void> _saveCheckpoint() async {
    final engine = _engine;
    if (engine == null) return;
    await DrishtiScope.of(context).progressRepository.saveCheckpoint(
          ActivityCheckpoint(
            lessonId: widget.lessonId,
            learningMode: 'explore',
            sectionIndex: engine.currentIndex,
            simulationStageId: engine.currentStage.id,
            updatedAt: DateTime.now().toUtc(),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const AccessiblePageScaffold(
        title: 'Explore Mode',
        body: LoadingState(message: 'Loading interactive simulation...'),
      );
    }

    final engine = _engine;
    if (engine == null) {
      return AccessiblePageScaffold(
        title: 'Explore Mode',
        body: EmptyState(
          title: 'Simulation Not Available Yet',
          message:
              'The full interactive simulation is currently available for the Water Cycle lesson. Try Listen or Read & Touch mode!',
          actionLabel: 'Return to Mode Selection',
          onAction: () => context.goNamed(
            'learningMode',
            pathParameters: {'lessonId': widget.lessonId},
          ),
        ),
      );
    }

    final textTheme = Theme.of(context).textTheme;
    final stage = engine.currentStage;

    if (engine.isCompleted) {
      return AccessiblePageScaffold(
        title: 'Explore Mode',
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.celebration, size: 64),
            const SizedBox(height: AppConstants.spaceMd),
            Semantics(
              header: true,
              child: Text(
                'Simulation Complete!',
                style: textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: AppConstants.spaceSm),
            Text(
              'You explored every stage of the Water Cycle from heating to rain.',
              style: textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppConstants.spaceLg),
            AccessibleButton(
              label: 'Take Adaptive Quiz',
              icon: Icons.quiz,
              onPressed: () => context.pushNamed(
                'quiz',
                pathParameters: {'lessonId': widget.lessonId},
              ),
            ),
            const SizedBox(height: AppConstants.spaceSm),
            AccessibleButton(
              label: 'Restart Simulation',
              icon: Icons.replay,
              outlined: true,
              onPressed: () async {
                setState(() {
                  engine.reset();
                  _feedbackText = null;
                });
                await _saveCheckpoint();
              },
            ),
            const SizedBox(height: AppConstants.spaceSm),
            AccessibleButton(
              label: 'Return to Mode Selection',
              icon: Icons.grid_view,
              outlined: true,
              onPressed: () => context.goNamed(
                'learningMode',
                pathParameters: {'lessonId': widget.lessonId},
              ),
            ),
          ],
        ),
      );
    }

    return AccessiblePageScaffold(
      title: 'Explore Mode',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DrishtiProgressIndicator(
            label: 'Stage ${stage.order} of ${engine.stages.length}',
            value: stage.order / engine.stages.length,
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Semantics(
            header: true,
            child: Text(stage.title, style: textTheme.headlineSmall),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Text(stage.prompt, style: textTheme.bodyLarge),
          const SizedBox(height: AppConstants.spaceMd),
          Text('Step 1: Make a Prediction', style: textTheme.titleMedium),
          const SizedBox(height: AppConstants.spaceXs),
          for (final prediction in stage.predictions) ...[
            AccessibleButton(
              label: engine.selectedPredictionId == prediction.id
                  ? '${prediction.label} (Selected)'
                  : prediction.label,
              icon: engine.selectedPredictionId == prediction.id
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              outlined: engine.selectedPredictionId != prediction.id,
              onPressed: () {
                final chosen = engine.selectPrediction(prediction.id);
                setState(() => _feedbackText = chosen?.feedback);
              },
            ),
            const SizedBox(height: AppConstants.spaceSm),
          ],
          if (_feedbackText != null) ...[
            Semantics(
              liveRegion: true,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        engine.selectedPrediction?.isCorrect == true
                            ? Icons.check_circle
                            : Icons.lightbulb_outline,
                        size: 24,
                      ),
                      const SizedBox(width: AppConstants.spaceSm),
                      Expanded(
                        child: Text(_feedbackText!, style: textTheme.bodyLarge),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
          ],
          Text('Step 2: Try It', style: textTheme.titleMedium),
          const SizedBox(height: AppConstants.spaceXs),
          AccessibleButton(
            label: stage.actionLabel,
            icon: Icons.science,
            onPressed: () async {
              setState(() => engine.performAction());
              await _saveCheckpoint();
            },
          ),
          if (engine.actionExecuted) ...[
            const SizedBox(height: AppConstants.spaceMd),
            Semantics(
              liveRegion: true,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(stage.outcomeTitle, style: textTheme.titleLarge),
                      const SizedBox(height: AppConstants.spaceXs),
                      Text(
                        stage.outcomeExplanation,
                        style: textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            AccessibleButton(
              label: engine.hasNextStage ? 'Next Stage' : 'Finish Simulation',
              icon: Icons.arrow_forward,
              onPressed: () async {
                final hadNext = engine.nextStage();
                setState(() => _feedbackText = null);
                await _saveCheckpoint();
                if (!hadNext && context.mounted) {
                  await DrishtiScope.of(context)
                      .progressRepository
                      .recordModeCompleted(
                        lessonId: widget.lessonId,
                        lessonTitle: widget.lessonId,
                        learningMode: 'explore',
                      );
                }
              },
            ),
          ],
          const SizedBox(height: AppConstants.spaceMd),
          AccessibleButton(
            label: 'Ask AI Tutor',
            icon: Icons.record_voice_over,
            outlined: true,
            onPressed: () => context.pushNamed(
              'tutor',
              extra: TutorContext(
                lessonId: widget.lessonId,
                learningMode: 'explore',
                sectionIndex: engine.currentIndex,
                simulationStageId: engine.currentStage.id,
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: 'Return to Mode Selection',
            icon: Icons.grid_view,
            outlined: true,
            onPressed: () async {
              await _saveCheckpoint();
              if (!context.mounted) return;
              context.goNamed(
                'learningMode',
                pathParameters: {'lessonId': widget.lessonId},
              );
            },
          ),
        ],
      ),
    );
  }
}

/// C. READ & TOUCH MODE
/// Structured headings, short accessible paragraphs, Braille-compatible text
/// representation, optional tactile activity instructions, and navigation.
class ReadTouchModeScreen extends StatefulWidget {
  const ReadTouchModeScreen({super.key, required this.lessonId});
  final String lessonId;

  @override
  State<ReadTouchModeScreen> createState() => _ReadTouchModeScreenState();
}

class _ReadTouchModeScreenState extends State<ReadTouchModeScreen> {
  LessonContent? _content;
  bool _loading = true;
  int _sectionIndex = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) _load();
  }

  Future<void> _load() async {
    final controller = DrishtiScope.of(context);
    final content =
        await controller.curriculumRepository.getLessonContent(widget.lessonId);
    final checkpoint =
        await controller.progressRepository.getCheckpoint(widget.lessonId);
    if (!mounted) return;
    setState(() {
      _content = content;
      if (checkpoint != null &&
          checkpoint.learningMode == 'read_touch' &&
          content != null &&
          checkpoint.sectionIndex < content.sections.length) {
        _sectionIndex = checkpoint.sectionIndex;
      }
      _loading = false;
    });
  }

  Future<void> _saveCheckpoint() async {
    await DrishtiScope.of(context).progressRepository.saveCheckpoint(
          ActivityCheckpoint(
            lessonId: widget.lessonId,
            learningMode: 'read_touch',
            sectionIndex: _sectionIndex,
            updatedAt: DateTime.now().toUtc(),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const AccessiblePageScaffold(
        title: 'Read & Touch Mode',
        body: LoadingState(message: 'Loading accessible sections...'),
      );
    }

    final sections = _content?.sections ?? const [];
    if (sections.isEmpty) {
      return AccessiblePageScaffold(
        title: 'Read & Touch Mode',
        body: EmptyState(
          title: 'No Reading Sections Yet',
          message: 'No sections are available for this lesson yet.',
          actionLabel: 'Back to Modes',
          onAction: () => context.pop(),
        ),
      );
    }

    final section = sections[_sectionIndex];
    final textTheme = Theme.of(context).textTheme;

    return AccessiblePageScaffold(
      title: 'Read & Touch Mode',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DrishtiProgressIndicator(
            label: 'Section ${_sectionIndex + 1} of ${sections.length}',
            value: (_sectionIndex + 1) / sections.length,
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Semantics(
            header: true,
            child: Text(section.title, style: textTheme.headlineSmall),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: Text(section.accessibleText, style: textTheme.bodyLarge),
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Braille-Compatible Text',
                      style: textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceXs),
                  Text(section.brailleText, style: textTheme.bodyLarge),
                  const SizedBox(height: AppConstants.spaceXs),
                  Text(
                    'Structured for screen readers and compatible refreshable Braille displays. Drishti does not generate physical Braille automatically.',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          if (section.tactileActivity != null) ...[
            const SizedBox(height: AppConstants.spaceMd),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.touch_app, size: 22),
                        const SizedBox(width: AppConstants.spaceSm),
                        Expanded(
                          child: Text(
                            'Optional Tactile Activity',
                            style: textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spaceXs),
                    Text(section.tactileActivity!, style: textTheme.bodyLarge),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppConstants.spaceLg),
          Row(
            children: [
              Expanded(
                child: AccessibleButton(
                  label: 'Previous',
                  icon: Icons.chevron_left,
                  outlined: true,
                  onPressed: _sectionIndex > 0
                      ? () async {
                          setState(() => _sectionIndex--);
                          await _saveCheckpoint();
                        }
                      : null,
                ),
              ),
              const SizedBox(width: AppConstants.spaceSm),
              Expanded(
                child: AccessibleButton(
                  label: 'Next',
                  icon: Icons.chevron_right,
                  onPressed: _sectionIndex + 1 < sections.length
                      ? () async {
                          final nextIndex = _sectionIndex + 1;
                          setState(() => _sectionIndex = nextIndex);
                          await _saveCheckpoint();
                          if (nextIndex + 1 >= sections.length && context.mounted) {
                            await DrishtiScope.of(context)
                                .progressRepository
                                .recordModeCompleted(
                                  lessonId: widget.lessonId,
                                  lessonTitle: widget.lessonId,
                                  learningMode: 'read_touch',
                                );
                          }
                        }
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AccessibleButton(
            label: 'Ask AI Tutor',
            icon: Icons.record_voice_over,
            outlined: true,
            onPressed: () => context.pushNamed(
              'tutor',
              extra: TutorContext(
                lessonId: widget.lessonId,
                learningMode: 'read_touch',
                sectionIndex: _sectionIndex,
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: 'Return to Mode Selection',
            icon: Icons.grid_view,
            outlined: true,
            onPressed: () async {
              await _saveCheckpoint();
              if (!context.mounted) return;
              context.goNamed(
                'learningMode',
                pathParameters: {'lessonId': widget.lessonId},
              );
            },
          ),
        ],
      ),
    );
  }
}
