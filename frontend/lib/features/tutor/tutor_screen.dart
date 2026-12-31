import 'dart:convert';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/network/drishti_api_client.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../services/audio_recorder_service.dart';
import '../../services/learning_audio_controller.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';
import '../../shared/widgets/narration_managed_content.dart';
import 'tutor_models.dart';

/// Drishti AI Tutor:
/// - Typed questions use the tutor endpoint and standalone TTS.
/// - Microphone questions use the combined `/api/voice/ask` endpoint.
/// - Voice responses use the audio returned by the combined endpoint.
class TutorScreen extends StatefulWidget {
  const TutorScreen({super.key, this.tutorContext});

  final TutorContext? tutorContext;

  @override
  State<TutorScreen> createState() => _TutorScreenState();
}

class _TutorScreenState extends State<TutorScreen> {
  final _questionController = TextEditingController();

  TutorInteractionState _state = TutorInteractionState.idle;
  List<String> _suggestions = const [];
  List<Map<String, dynamic>> _history = const [];

  String? _transcript;
  String? _sttProvider;
  String? _lastQuestion;
  TutorReply? _lastReply;
  String? _tutorProvider;
  String? _audioStatus;

  bool _audioPlaying = false;
  bool _audioLoading = false;
  bool _audioError = false;
  bool _isRecording = false;
  bool _initialized = false;
  String? _audioGeneratedForKey;
  LearningAudioController? _audioController;

  String? _errorMessage;

  String get _lessonId =>
      widget.tutorContext?.lessonId ?? 'les-water-cycle';

  void _onAudioStateChanged() {
    if (!mounted || _audioController == null) return;
    final playing = _audioController!.isPlaying &&
        _audioController!.activeMode == 'tutor';
    if (_audioPlaying != playing) {
      setState(() {
        _audioPlaying = playing;
        if (!playing &&
            _audioStatus != null &&
            _audioStatus!.startsWith('Playing')) {
          _audioStatus = 'Audio finished.';
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final ctrl = DrishtiScope.of(context).audioController;
    if (_audioController != ctrl) {
      _audioController?.removeListener(_onAudioStateChanged);
      _audioController = ctrl;
      _audioController!.addListener(_onAudioStateChanged);
    }

    if (!_initialized) {
      _initialized = true;
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    _audioController?.removeListener(_onAudioStateChanged);
    _audioController?.stop(onlyIfMode: 'tutor');
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final controller = DrishtiScope.of(context);

    try {
      final list = await controller.tutorRepository.getSuggestions(
        lessonId: _lessonId,
        language: controller.preferredLanguage,
      );

      List<Map<String, dynamic>> history = const [];

      final existingSession =
          controller.sessionIdForLesson(_lessonId);

      if (existingSession != null) {
        history = await controller.tutorRepository.getHistory(
          existingSession,
        );
      }

      if (!mounted) return;

      setState(() {
        _suggestions = list;
        _history = history;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not load tutor suggestions.';
      });
    }
  }

  Future<void> _handleMicrophoneTap() async {
    if (_state == TutorInteractionState.processing) return;

    final controller = DrishtiScope.of(context);
    final recorder = controller.recorderService;

    // Start recording.
    if (!_isRecording) {
      setState(() {
        _errorMessage = null;
        _audioStatus = null;
      });

      try {
        final allowed = await recorder.requestPermission();

        if (!allowed) {
          if (!mounted) return;

          setState(() {
            _errorMessage =
                'Microphone permission denied. You can type your question instead.';
            _state = TutorInteractionState.idle;
          });

          return;
        }

        await recorder.startRecording();

        if (!mounted) return;

        setState(() {
          _isRecording = true;
          _state = TutorInteractionState.listening;
        });
      } on RecordingException catch (e) {
        if (!mounted) return;

        setState(() {
          _isRecording = false;
          _errorMessage = e.message;
          _state = TutorInteractionState.idle;
        });
      } catch (_) {
        if (!mounted) return;

        setState(() {
          _isRecording = false;
          _errorMessage = 'Could not start microphone recording.';
          _state = TutorInteractionState.idle;
        });
      }

      return;
    }

    // Stop recording and send the audio to the combined voice endpoint.
    await controller.audioController.stop(onlyIfMode: 'tutor');
    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _state = TutorInteractionState.processing;
      _errorMessage = null;
      _audioStatus = 'Generating response and audio...';
      _audioPlaying = false;
      _audioLoading = true;
      _audioError = false;
    });

    try {
      final recorded = await recorder.stopRecording();

      final sessionId = await controller.ensureSession(
        lessonId: _lessonId,
        learningMode:
            widget.tutorContext?.learningMode ?? 'listen',
      );

      final result = await controller.voiceRepository.askWithVoice(
        sessionId: sessionId,
        audioBase64: base64Encode(recorded.bytes),
        filename: recorded.filename,
        language: controller.preferredLanguage,
      );

      // Extract the STT result.
      final transcriptMap =
          result['transcript'] as Map<String, dynamic>? ?? const {};

      final transcript =
          (transcriptMap['transcript'] as String? ?? '').trim();

      final sttProvider =
          transcriptMap['provider'] as String? ?? 'unknown';

      final needsRetry =
          result['needs_retry'] as bool? ?? false;

      final transcriptNote =
          transcriptMap['note'] as String?;

      if (!mounted) return;

      setState(() {
        _transcript =
            transcript.isEmpty ? null : transcript;
        _sttProvider = sttProvider;
      });

      // Handle unclear or empty speech.
      if (needsRetry || transcript.isEmpty) {
        setState(() {
          _state = TutorInteractionState.idle;
          _errorMessage = transcriptNote ??
              'No clear speech was recognized. Please try again or type.';
        });

        return;
      }

      // Extract the tutor response.
      final replyMap =
          result['reply'] as Map<String, dynamic>?;

      if (replyMap == null) {
        setState(() {
          _state = TutorInteractionState.idle;
          _errorMessage =
              'The tutor could not generate a response. Please try again.';
        });

        return;
      }

      final reply = TutorReply(
        spokenText: replyMap['spoken_text'] as String? ?? '',
        accessibleText:
            replyMap['accessible_text'] as String? ?? '',
        language:
            replyMap['language'] as String? ??
                controller.preferredLanguage,
        matched: replyMap['matched'] as bool? ?? false,
      );

      final tutorProvider =
          replyMap['provider'] as String? ?? 'unknown';

      // Extract the audio returned by the same backend request.
      final audioMap =
          result['audio'] as Map<String, dynamic>?;

      final audioAvailable =
          audioMap?['audio_available'] as bool? ?? false;

      final audioBase64 =
          audioMap?['audio_base64'] as String?;

      final audioProvider =
          audioMap?['provider'] as String? ?? 'unknown';

      final audioNote =
          audioMap?['note'] as String?;

      if (!mounted) return;

      _questionController.clear();

      setState(() {
        _lastQuestion = transcript;
        _lastReply = reply;
        _tutorProvider = tutorProvider;
        _state = TutorInteractionState.responding;
      });

      // Play tutor audio through the centralized priority controller (preempts
      // any lesson narration automatically). Reply text remains fully readable
      // in the Semantics tree without liveRegion overlap.
      final replyKey = 'tutor:${reply.spokenText.hashCode}';
      if (audioAvailable &&
          audioBase64 != null &&
          audioBase64.isNotEmpty) {
        _audioGeneratedForKey = replyKey;
        final playback =
            await controller.audioController.playTutorAudioBytes(
          sourceKey: replyKey,
          audioBase64: audioBase64,
          provider: audioProvider,
          speechSpeed: controller.accessibility.speechSpeed,
        );

        if (!mounted) return;

        setState(() {
          _audioLoading = false;
          _audioPlaying = playback.playbackStarted;
          _audioError = !playback.playbackStarted;
          _audioStatus = playback.playbackStarted
              ? 'Playing generated audio ($audioProvider)'
              : playback.errorMessage ??
                  playback.note ??
                  'Unable to play the generated audio.';
        });
      } else {
        _audioGeneratedForKey = null;
        setState(() {
          _audioLoading = false;
          _audioPlaying = false;
          _audioError = true;
          _audioStatus =
              audioNote ?? 'Audio unavailable ($audioProvider).';
        });
      }
    } on RecordingException catch (e) {
      if (!mounted) return;

      setState(() {
        _audioLoading = false;
        _state = TutorInteractionState.idle;
        _errorMessage = e.message;
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _audioLoading = false;
        _state = TutorInteractionState.idle;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _audioLoading = false;
        _state = TutorInteractionState.idle;
        _errorMessage =
            'Voice interaction failed. Please try again or type.';
      });
    }
  }

  /// Typed questions and suggested questions automatically generate and play TTS.
  Future<void> _submitQuestion(String rawQuestion) async {
    final question = rawQuestion.trim();

    if (question.isEmpty || _state == TutorInteractionState.processing) return;

    final controller = DrishtiScope.of(context);
    await controller.audioController.stop(onlyIfMode: 'tutor');
    if (!mounted) return;

    setState(() {
      _state = TutorInteractionState.processing;
      _errorMessage = null;
      _audioStatus = null;
      _audioPlaying = false;
      _audioLoading = false;
      _audioError = false;
      _lastQuestion = question;
    });

    try {
      final sessionId = await controller.ensureSession(
        lessonId: _lessonId,
        learningMode:
            widget.tutorContext?.learningMode ?? 'listen',
      );

      final replyMap = await controller.tutorRepository.ask(
        sessionId: sessionId,
        messageText: question,
        language: controller.preferredLanguage,
      );

      final reply = TutorReply(
        spokenText: replyMap['spoken_text'] as String? ?? '',
        accessibleText:
            replyMap['accessible_text'] as String? ?? '',
        language:
            replyMap['language'] as String? ??
                controller.preferredLanguage,
        matched: replyMap['matched'] as bool? ?? false,
      );

      final provider =
          replyMap['provider'] as String? ?? 'unknown';

      if (!mounted) return;

      _questionController.clear();

      setState(() {
        _lastReply = reply;
        _tutorProvider = provider;
        _state = TutorInteractionState.responding;
        _audioLoading = true;
        _audioStatus = 'Generating audio...';
      });

      // Always generate and play tutor response automatically.
      await _speakReply(reply, force: true);
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _audioLoading = false;
        _errorMessage = e.message;
        _state = TutorInteractionState.idle;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _audioLoading = false;
        _errorMessage =
            'Unable to reach the tutor service. Please retry.';
        _state = TutorInteractionState.idle;
      });
    }
  }

  /// Requests TTS for [reply] once per response key and starts playback.
  Future<void> _speakReply(TutorReply reply, {bool force = false}) async {
    final controller = DrishtiScope.of(context);
    final replyKey = 'tutor:${reply.spokenText.hashCode}';

    if (!force &&
        _audioGeneratedForKey == replyKey &&
        controller.audioService.hasReplayableAudio) {
      await controller.audioController.replay();
      if (!mounted) return;
      setState(() {
        _audioLoading = false;
        _audioPlaying = controller.audioController.isPlaying;
        _audioError = false;
        _audioStatus = 'Replaying generated audio.';
      });
      return;
    }

    setState(() {
      _audioLoading = true;
      _audioError = false;
      _audioStatus = 'Generating audio...';
    });

    try {
      final res = await controller.audioController.playTutorText(
        sourceKey: replyKey,
        spokenText: reply.spokenText,
        language: reply.language,
        speechSpeed: controller.accessibility.speechSpeed,
      );

      if (!mounted) return;

      _audioGeneratedForKey = res.audioAvailable ? replyKey : null;
      setState(() {
        _audioLoading = false;
        _audioPlaying = res.playbackStarted;
        _audioError = !res.playbackStarted;
        _audioStatus = res.playbackStarted
            ? 'Playing generated audio (${res.provider})'
            : res.errorMessage ??
                res.note ??
                'Audio unavailable (${res.provider}).';
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      _audioGeneratedForKey = null;
      setState(() {
        _audioLoading = false;
        _audioPlaying = false;
        _audioError = true;
        _audioStatus = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = DrishtiScope.of(context);
    final textTheme = Theme.of(context).textTheme;

    return AccessiblePageScaffold(
      title: 'Drishti Tutor',
      actions: [
        IconButton(
          tooltip: 'Close Tutor',
          icon: const Icon(Icons.close),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.goNamed('home');
            }
          },
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Single intentional status liveRegion (suppressed while Drishti TTS plays).
          Semantics(
            liveRegion: !_audioPlaying,
            label: 'Tutor status: ${_state.statusLabel}',
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceSm),
                child: Text(
                  _state.statusLabel,
                  style: textTheme.titleMedium,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),

          VoiceButton(
            label: _isRecording
                ? 'Stop Recording'
                : 'Speak to Tutor',
            isListening: _isRecording,
            semanticHint: _isRecording
                ? 'Stops recording and sends audio for processing'
                : 'Starts recording your question for the tutor',
            onPressed: _state == TutorInteractionState.processing
                ? null
                : _handleMicrophoneTap,
          ),

          if (_transcript != null) ...[
            const SizedBox(height: AppConstants.spaceSm),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceSm),
                child: Text(
                  'Transcript (${_sttProvider ?? 'stt'}): $_transcript',
                  style: textTheme.bodyMedium,
                ),
              ),
            ),
          ],

          if (_errorMessage != null) ...[
            const SizedBox(height: AppConstants.spaceSm),
            ErrorState(
              message: _errorMessage!,
              onRetry: _lastQuestion != null
                  ? () => _submitQuestion(_lastQuestion!)
                  : _loadInitialData,
            ),
          ],

          if (_lastReply != null) ...[
            const SizedBox(height: AppConstants.spaceMd),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_lastQuestion != null)
                      Text(
                        'You asked: $_lastQuestion',
                        style: textTheme.titleMedium,
                      ),

                    const SizedBox(height: AppConstants.spaceXs),

                    // Exclude semantics ONLY while Drishti TTS is actively
                    // speaking this reply so TalkBack does not duplicate it.
                    // Exposed again immediately on pause, stop, or completion.
                    NarrationManagedContent(
                      controller: controller.audioController,
                      mode: 'tutor',
                      child: Text(
                        _lastReply!.accessibleText,
                        style: textTheme.bodyLarge,
                      ),
                    ),

                    if (_tutorProvider != null) ...[
                      const SizedBox(height: AppConstants.spaceXs),
                      Text(
                        'Provider: $_tutorProvider',
                        style: textTheme.bodyMedium,
                      ),
                    ],

                    if (_audioLoading) ...[
                      const SizedBox(height: AppConstants.spaceXs),
                      const LinearProgressIndicator(),
                    ],

                    if (_audioStatus != null) ...[
                      const SizedBox(height: AppConstants.spaceXs),
                      Semantics(
                        liveRegion: _audioError,
                        child: Text(
                          _audioStatus!,
                          style: textTheme.bodyMedium,
                        ),
                      ),
                    ],

                    const SizedBox(height: AppConstants.spaceSm),

                    Wrap(
                      spacing: AppConstants.spaceSm,
                      runSpacing: AppConstants.spaceXs,
                      children: [
                        if (_audioPlaying)
                          AccessibleButton(
                            label: 'Pause Audio',
                            icon: Icons.pause,
                            outlined: true,
                            onPressed: () async {
                              await controller.audioController.pause();

                              if (!mounted) return;

                              setState(() {
                                _audioPlaying = false;
                                _audioError = false;
                                _audioStatus = 'Audio paused.';
                              });
                            },
                          ),

                        AccessibleButton(
                          label: 'Stop Audio',
                          icon: Icons.stop,
                          outlined: true,
                          onPressed: _audioPlaying || _audioLoading
                              ? () async {
                                  await controller.audioController
                                      .stop(onlyIfMode: 'tutor');

                                  if (!mounted) return;

                                  setState(() {
                                    _audioLoading = false;
                                    _audioPlaying = false;
                                    _audioError = false;
                                    _audioStatus = 'Audio stopped.';
                                  });
                                }
                              : null,
                        ),

                        AccessibleButton(
                          label: 'Replay Response',
                          icon: Icons.replay,
                          outlined: true,
                          onPressed: _audioLoading
                              ? null
                              : () => _speakReply(_lastReply!),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (_history.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spaceMd),
            Text(
              'Conversation History',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: AppConstants.spaceXs),

            for (final msg in _history)
              Padding(
                padding: const EdgeInsets.only(
                  bottom: AppConstants.spaceXs,
                ),
                child: Text(
                  '${msg['sender'] == 'child' ? 'You' : 'Tutor'}: ${msg['accessible_text']}',
                  style: textTheme.bodyMedium,
                ),
              ),
          ],

          const SizedBox(height: AppConstants.spaceMd),

          if (_suggestions.isNotEmpty) ...[
            Text(
              'Suggested Questions',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: AppConstants.spaceXs),

            for (final q in _suggestions) ...[
              AccessibleButton(
                label: q,
                icon: Icons.help_outline,
                outlined: true,
                onPressed:
                    _state == TutorInteractionState.processing
                        ? null
                        : () => _submitQuestion(q),
              ),
              const SizedBox(height: AppConstants.spaceXs),
            ],
          ],

          const SizedBox(height: AppConstants.spaceMd),

          Text(
            'Type Your Question',
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: AppConstants.spaceXs),

          TextField(
            controller: _questionController,
            decoration: const InputDecoration(
              labelText: 'Type a question',
              hintText: 'Ask about your lesson...',
            ),
            textInputAction: TextInputAction.send,
            onSubmitted: _submitQuestion,
          ),

          const SizedBox(height: AppConstants.spaceSm),

          AccessibleButton(
            label: 'Send Question',
            icon: Icons.send,
            onPressed: _state == TutorInteractionState.processing
                ? null
                : () => _submitQuestion(_questionController.text),
          ),

          const SizedBox(height: AppConstants.spaceLg),

          AccessibleButton(
            label: 'Close Tutor',
            icon: Icons.close,
            outlined: true,
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.goNamed('home');
              }
            },
          ),
        ],
      ),
    );
  }
}
