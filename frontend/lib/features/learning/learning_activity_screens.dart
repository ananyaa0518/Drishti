import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/network/drishti_api_client.dart';
import '../../data/models/lesson_content.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../services/learning_audio_controller.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';
import '../../shared/widgets/narration_managed_content.dart';
import '../tutor/tutor_models.dart';

/// A. LISTEN MODE — fetches lesson content and TTS strictly from FastAPI.
class ListenModeScreen extends StatefulWidget {
  const ListenModeScreen({super.key, required this.lessonId});
  final String lessonId;

  @override
  State<ListenModeScreen> createState() => _ListenModeScreenState();
}

class _ListenModeScreenState extends State<ListenModeScreen> {
  LessonContent? _content;
  String? _sessionId;
  bool _loading = true;
  String? _errorMessage;
  int _sectionIndex = 0;
  bool _isPlaying = false;
  bool _isPaused = false;
  bool _isCompleted = false;
  bool _audioFailed = false;
  String? _audioNote;
  double _playbackSpeed = 1.0;
  LearningAudioController? _audioController;

  void _onAudioStateChanged() {
    if (!mounted || _audioController == null) return;
    final playing =
        _audioController!.isPlaying && _audioController!.activeMode == 'listen';
    if (_isPlaying != playing) {
      setState(() {
        final wasPlaying = _isPlaying;
        _isPlaying = playing;
        if (wasPlaying && !playing && !_isPaused && !_audioFailed) {
          _isCompleted = true;
          _audioNote = 'Done';
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final audioCtrl = DrishtiScope.of(context).audioController;
    if (_audioController != audioCtrl) {
      _audioController?.removeListener(_onAudioStateChanged);
      _audioController = audioCtrl;
      _audioController!.addListener(_onAudioStateChanged);
    }
    if (_loading && _errorMessage == null) _load();
  }

  @override
  void dispose() {
    _audioController?.removeListener(_onAudioStateChanged);
    _audioController?.stop(onlyIfMode: 'listen');
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final controller = DrishtiScope.of(context);
      final content = await controller.curriculumRepository
          .getLessonContent(widget.lessonId);
      final sessionId = await controller.ensureSession(
        lessonId: widget.lessonId,
        learningMode: 'listen',
      );
      if (!mounted) return;
      setState(() {
        _content = content;
        _sessionId = sessionId;
        _playbackSpeed = controller.accessibility.speechSpeed;
        _loading = false;
      });
      if (content != null && content.sections.isNotEmpty) {
        _playSection(content.sections.first, force: false);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unable to load lesson from the backend.';
        _loading = false;
      });
    }
  }

  Future<void> _saveCheckpoint({bool completed = false}) async {
    final sessionId = _sessionId;
    if (sessionId == null) return;
    try {
      await DrishtiScope.of(context).sessionRepository.saveCheckpoint(
            sessionId: sessionId,
            learningMode: 'listen',
            sectionIndex: _sectionIndex,
            completed: completed,
          );
    } catch (_) {
      // Checkpoint sync errors are non-blocking for reading current section.
    }
  }

  Future<void> _playSection(LessonSection section, {bool force = true}) async {
    final controller = DrishtiScope.of(context);
    setState(() {
      _isPaused = false;
      _isCompleted = false;
      _audioFailed = false;
      _audioNote = null;
    });
    try {
      final res = await controller.audioController.playLessonNarration(
        sourceKey: 'listen:${widget.lessonId}:${section.id}',
        spokenText: section.spokenContent,
        mode: 'listen',
        language: controller.preferredLanguage,
        speechSpeed: _playbackSpeed,
        force: force,
      );
      if (!mounted || res == null) return;
      setState(() {
        _isPlaying = res.playbackStarted;
        _audioFailed = !res.playbackStarted;
        _audioNote = res.playbackStarted
            ? null
            : (res.errorMessage ??
                res.note ??
                'Audio unavailable. You can read the text below.');
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isPlaying = false;
        _audioFailed = true;
        _audioNote = e.message;
      });
    }
  }

  Future<void> _goToSection(int index) async {
    await DrishtiScope.of(context).audioController.stop(onlyIfMode: 'listen');
    final sections = _content?.sections ?? const [];
    final total = sections.length;
    setState(() {
      _sectionIndex = index;
      _isPlaying = false;
      _isPaused = false;
      _isCompleted = false;
      _audioFailed = false;
      _audioNote = null;
    });
    await _saveCheckpoint(completed: total > 0 && index + 1 >= total);
    if (index >= 0 && index < sections.length) {
      _playSection(sections[index], force: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const AccessiblePageScaffold(
        title: 'Listen Mode',
        body: LoadingState(message: 'Loading lesson from backend...'),
      );
    }
    if (_errorMessage != null) {
      return AccessiblePageScaffold(
        title: 'Listen Mode',
        body: ErrorState(message: _errorMessage!, onRetry: _load),
      );
    }

    final sections = _content?.sections ?? const [];
    if (sections.isEmpty) {
      return AccessiblePageScaffold(
        title: 'Listen Mode',
        body: EmptyState(
          title: 'No Audio Sections Yet',
          message: 'No sections were returned for this lesson.',
          actionLabel: 'Back to Modes',
          onAction: () => context.pop(),
        ),
      );
    }

    final section = sections[_sectionIndex];
    final textTheme = Theme.of(context).textTheme;

    return AccessiblePageScaffold(
      title: 'Listen Mode',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DrishtiProgressIndicator(
            label: 'Section ${_sectionIndex + 1} of ${sections.length}',
            value: (_sectionIndex + 1) / sections.length,
            showPercentage: false,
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
                  // Audio-first status row (replaces lengthy paragraph during playback).
                  if (_isPlaying) ...[
                    Row(
                      children: [
                        const ExcludeSemantics(
                          child: Icon(Icons.graphic_eq, size: 20),
                        ),
                        const SizedBox(width: AppConstants.spaceXs),
                        Text('Playing', style: textTheme.titleMedium),
                      ],
                    ),
                  ] else if (_isCompleted) ...[
                    Row(
                      children: [
                        const ExcludeSemantics(
                          child: Icon(Icons.check_circle_outline, size: 20),
                        ),
                        const SizedBox(width: AppConstants.spaceXs),
                        Semantics(
                          liveRegion: true,
                          child: Text('Done', style: textTheme.titleMedium),
                        ),
                      ],
                    ),
                  ] else if (_isPaused) ...[
                    Text('Paused', style: textTheme.titleMedium),
                  ],

                  // Accessible text fallback ONLY when TTS failed or stopped.
                  if (_audioFailed) ...[
                    if (_audioNote != null) ...[
                      Semantics(
                        liveRegion: true,
                        child: Text(_audioNote!, style: textTheme.bodyMedium),
                      ),
                      const SizedBox(height: AppConstants.spaceSm),
                    ],
                    Text(
                      section.spokenContent,
                      style: textTheme.bodyLarge,
                    ),
                  ] else if (!_isPlaying && _audioNote != null && !_isCompleted) ...[
                    const SizedBox(height: AppConstants.spaceXs),
                    Text(_audioNote!, style: textTheme.bodyMedium),
                  ],

                  const SizedBox(height: AppConstants.spaceSm),
                  // Compact Pause / Resume / Replay controls (no prominent Play Audio).
                  Wrap(
                    spacing: AppConstants.spaceSm,
                    runSpacing: AppConstants.spaceXs,
                    children: [
                      if (_isPlaying) ...[
                        OutlinedButton.icon(
                          onPressed: () async {
                            setState(() => _isPaused = true);
                            await DrishtiScope.of(context)
                                .audioController
                                .pause();
                          },
                          icon: const ExcludeSemantics(
                            child: Icon(Icons.pause, size: 20),
                          ),
                          label: const Text('Pause'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            setState(() {
                              _isPaused = false;
                              _isCompleted = false;
                              _audioNote = 'Stopped';
                            });
                            await DrishtiScope.of(context)
                                .audioController
                                .stop(onlyIfMode: 'listen');
                          },
                          icon: const ExcludeSemantics(
                            child: Icon(Icons.stop, size: 20),
                          ),
                          label: const Text('Stop'),
                        ),
                      ] else if (_isPaused) ...[
                        OutlinedButton.icon(
                          onPressed: () async {
                            final ctrl =
                                DrishtiScope.of(context).audioController;
                            setState(() {
                              _isPaused = false;
                              _isCompleted = false;
                              _audioNote = null;
                            });
                            await ctrl.replay();
                          },
                          icon: const ExcludeSemantics(
                            child: Icon(Icons.play_arrow, size: 20),
                          ),
                          label: const Text('Resume'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _playSection(section, force: true),
                          icon: const ExcludeSemantics(
                            child: Icon(Icons.replay, size: 20),
                          ),
                          label: const Text('Replay'),
                        ),
                      ] else ...[
                        OutlinedButton.icon(
                          onPressed: () => _playSection(section, force: true),
                          icon: const ExcludeSemantics(
                            child: Icon(Icons.replay, size: 20),
                          ),
                          label: const Text('Replay'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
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
          Semantics(
            header: true,
            child: Text('Playback Speed', style: textTheme.titleMedium),
          ),
          const SizedBox(height: AppConstants.spaceXs),
          Wrap(
            spacing: AppConstants.spaceSm,
            children: [0.75, 1.0, 1.25].map((speed) {
              final isSelected = (_playbackSpeed - speed).abs() < 0.01;
              return Semantics(
                button: true,
                selected: isSelected,
                label: 'Playback speed ${speed}x',
                excludeSemantics: true,
                child: ChoiceChip(
                  label: Text('${speed}x'),
                  selected: isSelected,
                  onSelected: (_) => setState(() => _playbackSpeed = speed),
                ),
              );
            }).toList(),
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
            onPressed: () => context.goNamed(
              'learningMode',
              pathParameters: {'lessonId': widget.lessonId},
            ),
          ),
        ],
      ),
    );
  }
}

/// B. EXPLORE MODE — delegates 100% of simulation state & transitions to FastAPI.
class ExploreModeScreen extends StatefulWidget {
  const ExploreModeScreen({super.key, required this.lessonId});
  final String lessonId;

  @override
  State<ExploreModeScreen> createState() => _ExploreModeScreenState();
}

class _ExploreModeScreenState extends State<ExploreModeScreen> {
  String? _sessionId;
  Map<String, dynamic>? _simState;
  String? _feedbackText;
  String? _outcomeTitle;
  String? _outcomeExplanation;
  bool _loading = true;
  bool _busy = false;
  String? _errorMessage;
  String? _audioNote;
  bool _isPlaying = false;
  bool _isPaused = false;
  String? _lastExploreKey;
  String? _lastExploreText;
  LearningAudioController? _audioController;

  void _onAudioStateChanged() {
    if (!mounted || _audioController == null) return;
    final playing = _audioController!.isPlaying &&
        _audioController!.activeMode == 'explore';
    if (_isPlaying != playing) {
      setState(() => _isPlaying = playing);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final audioCtrl = DrishtiScope.of(context).audioController;
    if (_audioController != audioCtrl) {
      _audioController?.removeListener(_onAudioStateChanged);
      _audioController = audioCtrl;
      _audioController!.addListener(_onAudioStateChanged);
    }
    if (_loading && _errorMessage == null) _load();
  }

  @override
  void dispose() {
    _audioController?.removeListener(_onAudioStateChanged);
    _audioController?.stop(onlyIfMode: 'explore');
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final controller = DrishtiScope.of(context);
      final sessionId = await controller.ensureSession(
        lessonId: widget.lessonId,
        learningMode: 'explore',
      );
      final state = await controller.simulationRepository.getState(
        sessionId: sessionId,
        lessonId: widget.lessonId,
      );
      if (!mounted) return;
      setState(() {
        _sessionId = sessionId;
        _simState = state;
        _loading = false;
      });
      _narrateStage(state);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unable to connect to the simulation service.';
        _loading = false;
      });
    }
  }

  Future<void> _sendAction(String action, {String? predictionId}) async {
    final sessionId = _sessionId;
    if (sessionId == null || _busy) return;
    setState(() {
      _busy = true;
      _errorMessage = null;
    });
    try {
      final res = await DrishtiScope.of(context)
          .simulationRepository
          .applyAction(
            sessionId: sessionId,
            lessonId: widget.lessonId,
            action: action,
            predictionId: predictionId,
          );
      if (!mounted) return;
      final newState = res['state'] as Map<String, dynamic>?;
      final feedback = res['feedback_accessible'] as String?;
      final outcomeTitle = res['outcome_title'] as String?;
      final outcomeExplanation = res['outcome_explanation'] as String?;
      setState(() {
        _simState = newState;
        _feedbackText = feedback;
        _outcomeTitle = outcomeTitle;
        _outcomeExplanation = outcomeExplanation;
        _busy = false;
      });
      final stage =
          (newState?['current_stage'] as Map<String, dynamic>?) ?? const {};
      final stageId = stage['id'] as String? ?? 'stage';
      if (action == 'predict' && feedback != null && feedback.isNotEmpty) {
        _narrateExploreText(
          sourceKey:
              'explore:${widget.lessonId}:$stageId:predict:${predictionId ?? 'none'}',
          text: feedback,
          force: true,
        );
      } else if (action == 'perform_action') {
        final combined = [outcomeTitle, outcomeExplanation]
            .whereType<String>()
            .where((s) => s.trim().isNotEmpty)
            .join('. ');
        if (combined.isNotEmpty) {
          _narrateExploreText(
            sourceKey: 'explore:${widget.lessonId}:$stageId:outcome',
            text: combined,
            force: true,
          );
        }
      } else if ((action == 'next_stage' || action == 'reset') &&
          newState != null) {
        _narrateStage(newState, force: action == 'reset');
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _busy = false;
      });
    }
  }

  void _narrateStage(Map<String, dynamic> state, {bool force = false}) {
    if (!mounted) return;
    final completed = state['completed'] as bool? ?? false;
    if (completed) {
      _narrateExploreText(
        sourceKey: 'explore:${widget.lessonId}:complete',
        text:
            'Simulation Complete! You can take the adaptive quiz or restart the simulation.',
        force: force,
      );
      return;
    }
    final stage = (state['current_stage'] as Map<String, dynamic>?) ?? const {};
    final stageId = stage['id'] as String? ?? 'stage';
    final title = stage['title'] as String? ?? 'Simulation Stage';
    final prompt = stage['prompt'] as String? ?? '';
    final spoken = prompt.isEmpty ? title : '$title. $prompt';
    _narrateExploreText(
      sourceKey: 'explore:${widget.lessonId}:$stageId:prompt',
      text: spoken,
      force: force,
    );
  }

  Future<void> _narrateExploreText({
    required String sourceKey,
    required String text,
    bool force = false,
  }) async {
    if (!mounted || text.trim().isEmpty) return;
    _lastExploreKey = sourceKey;
    _lastExploreText = text;
    if (_isPaused) {
      setState(() => _isPaused = false);
    }
    final controller = DrishtiScope.of(context);
    final res = await controller.audioController.playLessonNarration(
      sourceKey: sourceKey,
      spokenText: text,
      mode: 'explore',
      language: controller.preferredLanguage,
      speechSpeed: controller.accessibility.speechSpeed,
      force: force,
    );
    if (!mounted || res == null) return;
    if (res.errorMessage != null || !res.playbackStarted) {
      setState(() {
        _audioNote = res.errorMessage ??
            res.note ??
            'Audio narration is currently unavailable. You can read the text below.';
      });
    } else if (_audioNote != null) {
      setState(() => _audioNote = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const AccessiblePageScaffold(
        title: 'Explore Mode',
        body: LoadingState(message: 'Loading simulation from backend...'),
      );
    }
    if (_errorMessage != null && _simState == null) {
      return AccessiblePageScaffold(
        title: 'Explore Mode',
        body: ErrorState(message: _errorMessage!, onRetry: _load),
      );
    }

    final state = _simState;
    if (state == null) {
      return AccessiblePageScaffold(
        title: 'Explore Mode',
        body: EmptyState(
          title: 'Simulation Unavailable',
          message: 'No simulation state was returned by the backend.',
          actionLabel: 'Return to Mode Selection',
          onAction: () => context.goNamed(
            'learningMode',
            pathParameters: {'lessonId': widget.lessonId},
          ),
        ),
      );
    }

    final textTheme = Theme.of(context).textTheme;
    final completed = state['completed'] as bool? ?? false;
    final stage = (state['current_stage'] as Map<String, dynamic>?) ?? const {};
    final stageOrder = (stage['order'] as num?)?.toInt() ?? 1;
    final totalStages = (state['total_stages'] as num?)?.toInt() ?? 1;
    final actionExecuted = state['action_executed'] as bool? ?? false;
    final hasNext = stage['has_next_stage'] as bool? ?? false;
    final selectedPred = state['selected_prediction_id'] as String?;
    final predictions = (stage['predictions'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .toList() ??
        const [];

    if (completed) {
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
              onPressed: () => _sendAction('reset'),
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
            label: 'Stage $stageOrder of $totalStages',
            value: stageOrder / totalStages,
            showPercentage: false,
          ),
          const SizedBox(height: AppConstants.spaceMd),
          if (_errorMessage != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceSm),
                child: Text(_errorMessage!, style: textTheme.bodyMedium),
              ),
            ),
            const SizedBox(height: AppConstants.spaceSm),
          ],
          if (_audioNote != null) ...[
            Semantics(
              liveRegion: true,
              child: Text(_audioNote!, style: textTheme.bodyMedium),
            ),
            const SizedBox(height: AppConstants.spaceSm),
          ],
          Semantics(
            header: true,
            child: Text(
              stage['title'] as String? ?? 'Simulation Stage',
              style: textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          NarrationManagedContent(
            controller: DrishtiScope.of(context).audioController,
            mode: 'explore',
            child: Text(
              stage['prompt'] as String? ?? '',
              style: textTheme.bodyLarge,
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Wrap(
            spacing: AppConstants.spaceSm,
            runSpacing: AppConstants.spaceXs,
            children: [
              if (_isPlaying)
                OutlinedButton.icon(
                  onPressed: () async {
                    setState(() => _isPaused = true);
                    await _audioController?.pause();
                  },
                  icon: const ExcludeSemantics(
                    child: Icon(Icons.pause, size: 20),
                  ),
                  label: const Text('Pause'),
                )
              else if (_isPaused)
                OutlinedButton.icon(
                  onPressed: () async {
                    setState(() => _isPaused = false);
                    await _audioController?.replay();
                  },
                  icon: const ExcludeSemantics(
                    child: Icon(Icons.play_arrow, size: 20),
                  ),
                  label: const Text('Resume'),
                ),
              OutlinedButton.icon(
                onPressed: _lastExploreText == null
                    ? null
                    : () => _narrateExploreText(
                          sourceKey: _lastExploreKey ??
                              'explore:${widget.lessonId}:replay',
                          text: _lastExploreText!,
                          force: true,
                        ),
                icon: const ExcludeSemantics(
                  child: Icon(Icons.replay, size: 20),
                ),
                label: const Text('Replay'),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Text('Predict', style: textTheme.titleMedium),
          const SizedBox(height: AppConstants.spaceXs),
          for (final pred in predictions) ...[
            AccessibleButton(
              label: selectedPred == pred['id']
                  ? '${pred['label']} (Selected)'
                  : (pred['label'] as String? ?? ''),
              selected: selectedPred == pred['id'],
              semanticHint: 'Double tap to choose this prediction',
              icon: selectedPred == pred['id']
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              outlined: selectedPred != pred['id'],
              onPressed: _busy
                  ? null
                  : () => _sendAction(
                        'predict',
                        predictionId: pred['id'] as String?,
                      ),
            ),
            const SizedBox(height: AppConstants.spaceSm),
          ],
          if (_feedbackText != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                child: NarrationManagedContent(
                  controller: DrishtiScope.of(context).audioController,
                  mode: 'explore',
                  child: Text(_feedbackText!, style: textTheme.bodyLarge),
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
          ],
          Text('Try It', style: textTheme.titleMedium),
          const SizedBox(height: AppConstants.spaceXs),
          AccessibleButton(
            label: stage['action_label'] as String? ?? 'Perform Action',
            icon: Icons.science,
            onPressed: _busy ? null : () => _sendAction('perform_action'),
          ),
          if (actionExecuted) ...[
            if (_outcomeTitle != null || _outcomeExplanation != null) ...[
              const SizedBox(height: AppConstants.spaceMd),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_outcomeTitle != null)
                        Semantics(
                          header: true,
                          child: Text(
                            _outcomeTitle!,
                            style: textTheme.titleLarge,
                          ),
                        ),
                      if (_outcomeExplanation != null)
                        NarrationManagedContent(
                          controller: DrishtiScope.of(context).audioController,
                          mode: 'explore',
                          child: Text(
                            _outcomeExplanation!,
                            style: textTheme.bodyLarge,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppConstants.spaceMd),
            AccessibleButton(
              label: hasNext ? 'Next Stage' : 'Finish Simulation',
              icon: Icons.arrow_forward,
              onPressed: _busy ? null : () => _sendAction('next_stage'),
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
                sectionIndex: stageOrder - 1,
                simulationStageId: stage['id'] as String?,
              ),
            ),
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
}

/// C. READ & TOUCH MODE — fetches structured sections from FastAPI.
class ReadTouchModeScreen extends StatefulWidget {
  const ReadTouchModeScreen({super.key, required this.lessonId});
  final String lessonId;

  @override
  State<ReadTouchModeScreen> createState() => _ReadTouchModeScreenState();
}

class _ReadTouchModeScreenState extends State<ReadTouchModeScreen> {
  LessonContent? _content;
  String? _sessionId;
  bool _loading = true;
  String? _errorMessage;
  String? _audioNote;
  bool _isPlaying = false;
  bool _isPaused = false;
  int _sectionIndex = 0;
  LearningAudioController? _audioController;

  void _onAudioStateChanged() {
    if (!mounted || _audioController == null) return;
    final playing = _audioController!.isPlaying &&
        _audioController!.activeMode == 'read_touch';
    if (_isPlaying != playing) {
      setState(() => _isPlaying = playing);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final audioCtrl = DrishtiScope.of(context).audioController;
    if (_audioController != audioCtrl) {
      _audioController?.removeListener(_onAudioStateChanged);
      _audioController = audioCtrl;
      _audioController!.addListener(_onAudioStateChanged);
    }
    if (_loading && _errorMessage == null) _load();
  }

  @override
  void dispose() {
    _audioController?.removeListener(_onAudioStateChanged);
    _audioController?.stop(onlyIfMode: 'read_touch');
    super.dispose();
  }

  Future<void> _narrateSection(LessonSection section, {bool force = false}) async {
    if (!mounted) return;
    final controller = DrishtiScope.of(context);
    final text = section.spokenContent.trim().isNotEmpty
        ? section.spokenContent
        : section.accessibleText;
    final res = await controller.audioController.playLessonNarration(
      sourceKey: 'read_touch:${widget.lessonId}:${section.id}',
      spokenText: text,
      mode: 'read_touch',
      language: controller.preferredLanguage,
      speechSpeed: controller.accessibility.speechSpeed,
      force: force,
    );
    if (!mounted || res == null) return;
    if (res.errorMessage != null || !res.playbackStarted) {
      setState(() {
        _audioNote = res.errorMessage ??
            res.note ??
            'Audio narration is currently unavailable. You can read the text below.';
      });
    } else if (_audioNote != null) {
      setState(() => _audioNote = null);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final controller = DrishtiScope.of(context);
      final content = await controller.curriculumRepository
          .getLessonContent(widget.lessonId);
      final sessionId = await controller.ensureSession(
        lessonId: widget.lessonId,
        learningMode: 'read_touch',
      );
      if (!mounted) return;
      setState(() {
        _content = content;
        _sessionId = sessionId;
        _loading = false;
      });
      if (content != null && content.sections.isNotEmpty) {
        _narrateSection(content.sections.first, force: false);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _saveCheckpoint({bool completed = false}) async {
    final sessionId = _sessionId;
    if (sessionId == null) return;
    try {
      await DrishtiScope.of(context).sessionRepository.saveCheckpoint(
            sessionId: sessionId,
            learningMode: 'read_touch',
            sectionIndex: _sectionIndex,
            completed: completed,
          );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const AccessiblePageScaffold(
        title: 'Read & Touch Mode',
        body: LoadingState(message: 'Loading accessible sections...'),
      );
    }
    if (_errorMessage != null) {
      return AccessiblePageScaffold(
        title: 'Read & Touch Mode',
        body: ErrorState(message: _errorMessage!, onRetry: _load),
      );
    }

    final sections = _content?.sections ?? const [];
    if (sections.isEmpty) {
      return AccessiblePageScaffold(
        title: 'Read & Touch Mode',
        body: EmptyState(
          title: 'No Reading Sections Yet',
          message: 'No sections were returned for this lesson.',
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
            showPercentage: false,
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
              child: NarrationManagedContent(
                controller: DrishtiScope.of(context).audioController,
                mode: 'read_touch',
                child: Text(
                  section.accessibleText,
                  style: textTheme.bodyLarge,
                ),
              ),
            ),
          ),
          if (_audioNote != null) ...[
            const SizedBox(height: AppConstants.spaceSm),
            Semantics(
              liveRegion: true,
              child: Text(_audioNote!, style: textTheme.bodyMedium),
            ),
          ],
          const SizedBox(height: AppConstants.spaceSm),
          Wrap(
            spacing: AppConstants.spaceSm,
            runSpacing: AppConstants.spaceXs,
            children: [
              if (_isPlaying)
                OutlinedButton.icon(
                  onPressed: () async {
                    setState(() => _isPaused = true);
                    await _audioController?.pause();
                  },
                  icon: const ExcludeSemantics(
                    child: Icon(Icons.pause, size: 20),
                  ),
                  label: const Text('Pause'),
                )
              else if (_isPaused)
                OutlinedButton.icon(
                  onPressed: () async {
                    setState(() => _isPaused = false);
                    await _audioController?.replay();
                  },
                  icon: const ExcludeSemantics(
                    child: Icon(Icons.play_arrow, size: 20),
                  ),
                  label: const Text('Resume'),
                ),
              OutlinedButton.icon(
                onPressed: () => _narrateSection(section, force: true),
                icon: const ExcludeSemantics(
                  child: Icon(Icons.replay, size: 20),
                ),
                label: const Text('Replay'),
              ),
            ],
          ),
          if (section.tactileActivity != null) ...[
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
                        'Optional Tactile Activity',
                        style: textTheme.titleMedium,
                      ),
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
                          final prev = _sectionIndex - 1;
                          await _audioController?.stop(
                            onlyIfMode: 'read_touch',
                          );
                          setState(() => _sectionIndex = prev);
                          await _saveCheckpoint();
                          _narrateSection(sections[prev], force: false);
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
                          final next = _sectionIndex + 1;
                          await _audioController?.stop(
                            onlyIfMode: 'read_touch',
                          );
                          setState(() => _sectionIndex = next);
                          await _saveCheckpoint(
                            completed: next + 1 >= sections.length,
                          );
                          _narrateSection(sections[next], force: false);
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
            onPressed: () => context.goNamed(
              'learningMode',
              pathParameters: {'lessonId': widget.lessonId},
            ),
          ),
        ],
      ),
    );
  }
}
