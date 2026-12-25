import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shake/shake.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import 'preferences_service.dart';
import 'protection_service.dart';

class TriggerService extends ChangeNotifier {
  TriggerService({ProtectionService? protection})
      : _protection = protection ?? ProtectionService();

  final PreferencesService _prefs = PreferencesService();
  final ProtectionService _protection;
  final stt.SpeechToText _speech = stt.SpeechToText();
  ShakeDetector? _shakeDetector;
  Timer? _speechRestart;

  bool _isProtected = false;
  bool _isListening = false;
  bool _isSpeechPaused = false;
  bool _speechAvailable = false;
  bool _runsInBackground = false;
  VoidCallback? onTrigger;

  bool get isProtected => _isProtected;
  bool get isListening => _isListening;
  bool get isShakeActive => _shakeDetector != null;

  /// False when detection only works while the app is open.
  bool get runsInBackground => _runsInBackground;

  /// Turns protection on. Safe to call again when it is already on.
  Future<void> turnOn() async {
    if (_isProtected) return;
    _isProtected = true;
    _isSpeechPaused = false;
    _startShake();
    notifyListeners();

    // The service must be running before the microphone is used in the background.
    _runsInBackground = await _protection.start();
    if (!_isProtected) {
      await _protection.stop();
      return;
    }
    await _startSpeech();
    notifyListeners();
  }

  Future<void> turnOff() async {
    _isProtected = false;
    _runsInBackground = false;
    _shakeDetector?.stopListening();
    _shakeDetector = null;
    _stopSpeech();
    notifyListeners();
    await _protection.stop();
  }

  /// Frees the microphone so an alert can record.
  void pauseSpeech() {
    _isSpeechPaused = true;
    _stopSpeech();
    notifyListeners();
  }

  void resumeSpeech() {
    _isSpeechPaused = false;
    _scheduleListening();
  }

  void _startShake() {
    _shakeDetector ??= ShakeDetector.autoStart(
      onPhoneShake: (_) => onTrigger?.call(),
      shakeThresholdGravity: 2.7,
      // One hard bump is not enough, so walking or dropping the phone is less
      // likely to start an alert.
      minimumShakeCount: 3,
    );
  }

  Future<void> _startSpeech() async {
    try {
      _speechAvailable = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') _scheduleListening();
        },
        onError: (error) {
          debugPrint('Speech error: $error');
          _scheduleListening();
        },
      );
    } catch (e) {
      debugPrint('Speech is not available: $e');
      _speechAvailable = false;
    }
    if (_speechAvailable) await _listen();
  }

  /// Android ends every listening session after a pause, so start a new one.
  void _scheduleListening() {
    _speechRestart?.cancel();
    if (!_isProtected || _isSpeechPaused || !_speechAvailable) return;
    _speechRestart = Timer(const Duration(seconds: 1), _listen);
  }

  Future<void> _listen() async {
    final keyword = (await _prefs.getKeyword()).trim().toLowerCase();
    if (!_isProtected || _isSpeechPaused || keyword.isEmpty || _speech.isListening) return;
    try {
      await _speech.listen(
        onResult: (result) {
          if (result.recognizedWords.toLowerCase().contains(keyword)) onTrigger?.call();
        },
        listenFor: const Duration(hours: 1),
        pauseFor: const Duration(seconds: 10),
        listenOptions: stt.SpeechListenOptions(
          listenMode: stt.ListenMode.dictation,
          cancelOnError: false,
          partialResults: true,
        ),
      );
      _isListening = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Could not start listening: $e');
      _scheduleListening();
    }
  }

  void _stopSpeech() {
    _speechRestart?.cancel();
    _speech.stop();
    _isListening = false;
  }
}
