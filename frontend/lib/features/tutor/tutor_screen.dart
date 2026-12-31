import 'dart:convert';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/network/drishti_api_client.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../services/audio_recorder_service.dart';
import '../../services/audio_service.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';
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
  bool _isRecording = false;
  bool _initialized = false;
  AudioService? _audioService;

  String? _errorMessage;

  String get _lessonId =>
      widget.tutorContext?.lessonId ?? 'les-water-cycle';

  bool get _isAccessibleNavActive =>
      MediaQuery.maybeOf(context)?.accessibleNavigation ?? false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final service = DrishtiScope.of(context).audioService;
    if (_audioService != service) {
      _audioService?.onPlaybackStateChanged = null;
      _audioService = service;
      _audioService!.onPlaybackStateChanged = (playing) {
        if (!mounted) return;
        if (_audioPlaying != playing) {
          setState(() {
            _audioPlaying = playing;
            if (!playing && _audioStatus != null &&
                _audioStatus!.startsWith('Playing')) {
              _audioStatus = 'Audio finished.';
            }
          });
        }
      };
    }

    if (!_initialized) {
      _initialized = true;
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    _audioService?.onPlaybackStateChanged = null;
    _audioService?.stop();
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
    setState(() {
      _isRecording = false;
      _state = TutorInteractionState.processing;
      _errorMessage = null;
      _audioStatus = null;
      _audioPlaying = false;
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

      // Avoid dual-speech collision when TalkBack / accessible navigation is active:
      // announce reply once via liveRegion and keep explicit Play/Replay controls.
      final accessibleNavActive = _isAccessibleNavActive;
      if (accessibleNavActive) {
        setState(() {
          _audioPlaying = false;
          _audioStatus = audioAvailable &&
                  audioBase64 != null &&
                  audioBase64.isNotEmpty
              ? 'Audio ready ($audioProvider). Tap Play Audio to listen.'
              : (audioNote ?? 'Audio unavailable ($audioProvider).');
        });
      } else if (audioAvailable &&
          audioBase64 != null &&
          audioBase64.isNotEmpty) {
        final playback = await controller.audioService.playAudioBytes(
          audioBase64: audioBase64,
          provider: audioProvider,
          speechSpeed: controller.accessibility.speechSpeed,
        );

        if (!mounted) return;

        setState(() {
          _audioPlaying = playback.playbackStarted;
          _audioStatus = playback.playbackStarted
              ? 'Playing generated audio ($audioProvider)'
              : playback.errorMessage ??
                  playback.note ??
                  'Unable to play the generated audio.';
        });
      } else {
        setState(() {
          _audioPlaying = false;
          _audioStatus =
              audioNote ?? 'Audio unavailable ($audioProvider).';
        });
      }
    } on RecordingException catch (e) {
      if (!mounted) return;

      setState(() {
        _state = TutorInteractionState.idle;
        _errorMessage = e.message;
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _state = TutorInteractionState.idle;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _state = TutorInteractionState.idle;
        _errorMessage =
            'Voice interaction failed. Please try again or type.';
      });
    }
  }

  /// Typed questions and suggested questions retain the existing flow.
  Future<void> _submitQuestion(String rawQuestion) async {
    final question = rawQuestion.trim();

    if (question.isEmpty) return;

    final controller = DrishtiScope.of(context);

    setState(() {
      _state = TutorInteractionState.processing;
      _errorMessage = null;
      _audioStatus = null;
      _audioPlaying = false;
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
      });

      if (!_isAccessibleNavActive) {
        await _speakReply(reply);
      } else {
        setState(() {
          _audioPlaying = false;
          _audioStatus = 'Tap Play Audio to hear this reply.';
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.message;
        _state = TutorInteractionState.idle;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            'Unable to reach the tutor service. Please retry.';
        _state = TutorInteractionState.idle;
      });
    }
  }

  /// Standalone TTS remains available for typed questions.
  Future<void> _speakReply(TutorReply reply) async {
    final controller = DrishtiScope.of(context);

    try {
      final res = await controller.audioService.playSpokenText(
        reply.spokenText,
        language: reply.language,
        speechSpeed: controller.accessibility.speechSpeed,
      );

      if (!mounted) return;

      setState(() {
        _audioPlaying = res.playbackStarted;
        _audioStatus = res.playbackStarted
            ? 'Playing generated audio (${res.provider})'
            : res.errorMessage ??
                res.note ??
                'Audio unavailable (${res.provider}).';
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _audioPlaying = false;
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

                    // Intentional single reply liveRegion: active when TalkBack is
                    // reading the reply (and paused while Drishti TTS is playing).
                    Semantics(
                      liveRegion: !_audioPlaying,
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

                    if (_audioStatus != null) ...[
                      const SizedBox(height: AppConstants.spaceXs),
                      Text(
                        _audioStatus!,
                        style: textTheme.bodyMedium,
                      ),
                    ],

                    const SizedBox(height: AppConstants.spaceSm),

                    Wrap(
                      spacing: AppConstants.spaceSm,
                      runSpacing: AppConstants.spaceXs,
                      children: [
                        AccessibleButton(
                          label: _audioPlaying
                              ? 'Pause Audio'
                              : 'Play Audio',
                          icon: _audioPlaying
                              ? Icons.pause
                              : Icons.play_arrow,
                          outlined: true,
                          onPressed: () async {
                            if (_audioPlaying) {
                              await controller.audioService.pause();

                              if (!mounted) return;

                              setState(() {
                                _audioPlaying = false;
                                _audioStatus = 'Audio paused.';
                              });
                            } else {
                              await _speakReply(_lastReply!);
                            }
                          },
                        ),

                        AccessibleButton(
                          label: 'Stop Audio',
                          icon: Icons.stop,
                          outlined: true,
                          onPressed: () async {
                            await controller.audioService.stop();

                            if (!mounted) return;

                            setState(() {
                              _audioPlaying = false;
                              _audioStatus = 'Audio stopped.';
                            });
                          },
                        ),

                        AccessibleButton(
                          label: 'Replay Response',
                          icon: Icons.replay,
                          outlined: true,
                          onPressed: () => _speakReply(_lastReply!),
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
