import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Talks to the Android foreground service that keeps Amaan running when the
/// app is not on screen (see ProtectionService.kt).
class ProtectionService {
  static const MethodChannel _channel = MethodChannel('amaan/protection');

  /// Called when the user taps the button on the alert notification.
  VoidCallback? onAlertAction;

  /// Called when the user taps "Turn off" on the protection notification.
  VoidCallback? onTurnedOff;

  void listen() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'alertAction') onAlertAction?.call();
      if (call.method == 'turnedOff') onTurnedOff?.call();
    });
  }

  /// Returns false when the background service could not start, for example
  /// because the microphone and location permissions were both refused.
  Future<bool> start() async => await _invoke<bool>('start') ?? false;

  Future<void> stop() => _invoke<void>('stop');

  Future<void> showAlert({
    required String title,
    required String text,
    required String button,
  }) =>
      _invoke<void>('showAlert', {'title': title, 'text': text, 'button': button});

  Future<void> clearAlert() => _invoke<void>('clearAlert');

  Future<T?> _invoke<T>(String method, [Map<String, Object>? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      return null; // Only Android has this service.
    } on PlatformException catch (e) {
      debugPrint('Protection service error: $e');
      return null;
    }
  }
}
