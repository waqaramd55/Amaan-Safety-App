import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sms_sender_background/sms_sender.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/contact.dart';
import 'audio_service.dart';
import 'email_service.dart';
import 'location_service.dart';
import 'preferences_service.dart';
import 'protection_service.dart';

enum AlertState { idle, countdown, sending, sent }

/// Runs an alert from countdown to sending. It does not depend on any screen,
/// so it also works while the app is in the background.
class AlertService extends ChangeNotifier {
  AlertService({
    PreferencesService? preferences,
    LocationService? location,
    AudioService? audio,
    EmailService? email,
    ProtectionService? protection,
    Future<bool> Function(String phoneNumber, String message)? sendSms,
    bool Function()? isAppVisible,
  })  : _prefs = preferences ?? PreferencesService(),
        _location = location ?? LocationService(),
        _audio = audio ?? AudioService(),
        _email = email ?? EmailService(),
        _protection = protection ?? ProtectionService(),
        _sendSmsOverride = sendSms,
        _isAppVisible = isAppVisible ?? _defaultIsAppVisible;

  static const int visibleCountdown = 5;

  /// Longer, because the phone may be in a pocket or bag.
  static const int backgroundCountdown = 10;

  final PreferencesService _prefs;
  final LocationService _location;
  final AudioService _audio;
  final EmailService _email;
  final ProtectionService _protection;
  final Future<bool> Function(String, String)? _sendSmsOverride;
  final bool Function() _isAppVisible;

  VoidCallback? onStarted;
  VoidCallback? onSending;
  VoidCallback? onEnded;

  AlertState _state = AlertState.idle;
  int _countdown = 0;
  int _countdownTotal = visibleCountdown;
  Timer? _timer;
  List<Contact> _contacts = [];
  final Map<String, String> _statuses = {};

  AlertState get state => _state;
  int get countdown => _countdown;
  int get countdownTotal => _countdownTotal;
  List<Contact> get contacts => List.unmodifiable(_contacts);
  String smsStatus(Contact c) => _statuses[c.phoneNumber] ?? 'Pending...';
  String emailStatus(Contact c) => _statuses['${c.phoneNumber}_email'] ?? 'Pending...';

  static bool _defaultIsAppVisible() =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  /// Starts the countdown. Ignored while another alert is running, so repeated
  /// shakes do not send several alerts.
  void start() {
    if (_state != AlertState.idle) return;
    _countdownTotal = _isAppVisible() ? visibleCountdown : backgroundCountdown;
    _countdown = _countdownTotal;
    _contacts = [];
    _statuses.clear();
    _state = AlertState.countdown;
    _protection.showAlert(
      title: 'Emergency alert starting',
      text: 'Your contacts will be alerted in $_countdownTotal seconds.',
      button: 'Cancel alert',
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_countdown > 1) {
        _countdown--;
        notifyListeners();
      } else {
        _timer?.cancel();
        _send();
      }
    });
    notifyListeners();
    onStarted?.call();
  }

  /// Cancels the countdown, or ends the alert once it has been sent.
  Future<void> dismiss() async {
    if (_state != AlertState.countdown && _state != AlertState.sent) return;
    _timer?.cancel();
    _state = AlertState.idle;
    notifyListeners();
    onEnded?.call();
    await _protection.clearAlert();
    await _audio.stopAlarm();
    await _audio.stopRecording();
  }

  Future<void> _send() async {
    _countdown = 0;
    _state = AlertState.sending;
    notifyListeners();
    onSending?.call();

    await _audio.playAlarm();
    await _audio.startRecording();

    var link = 'Location unavailable';
    try {
      final position = await _location
          .getCurrentLocation()
          .timeout(const Duration(seconds: 5), onTimeout: () => null);
      if (position != null) link = _location.getGoogleMapsLink(position);
    } catch (e) {
      debugPrint('Location error: $e');
    }

    final message = 'EMERGENCY! I need help. My current location: $link';
    try {
      _contacts = await _prefs.getContacts();
    } catch (e) {
      debugPrint('Could not read contacts: $e');
    }
    for (final contact in _contacts) {
      _statuses[contact.phoneNumber] = 'Sending SMS...';
      unawaited(_alertBySms(contact, message));
      if (contact.email.isNotEmpty) {
        _statuses['${contact.phoneNumber}_email'] = 'Sending Email...';
        unawaited(_alertByEmail(contact, message));
      }
    }

    _state = AlertState.sent;
    notifyListeners();
    await _protection.showAlert(
      title: _contacts.isEmpty ? 'No emergency contacts' : 'Emergency alert sent',
      text: _contacts.isEmpty
          ? 'Nobody was alerted. Add contacts in Safety Setup.'
          : 'Open Amaan to see who was alerted.',
      button: "I'm safe",
    );
  }

  Future<void> _alertByEmail(Contact contact, String message) async {
    var success = false;
    try {
      success = await _email.sendEmergencyEmail(contact.email, message);
    } catch (e) {
      debugPrint('Email error: $e');
    }
    _setStatus('${contact.phoneNumber}_email',
        success ? 'Email Sent Automatically ✅' : 'Email Failed ❌');
  }

  Future<void> _alertBySms(Contact contact, String message) async {
    final number = contact.phoneNumber;
    try {
      if (await (_sendSmsOverride ?? _sendBackgroundSms)(number, message)) {
        _setStatus(number, 'SMS Sent Automatically ✅');
        return;
      }
      _setStatus(number, 'SMS Permission Denied ❌');
    } catch (e) {
      debugPrint('SMS error: $e');
      _setStatus(number, 'Background SMS Failed ❌');
    }

    // The messaging app can only be opened while Amaan is on screen.
    if (!_isAppVisible()) return;
    final uri = Uri(scheme: 'sms', path: number, queryParameters: {'body': message});
    try {
      if (await canLaunchUrl(uri)) await launchUrl(uri);
    } catch (e) {
      debugPrint('Error opening messages: $e');
    }
  }

  Future<bool> _sendBackgroundSms(String number, String message) async {
    if (!Platform.isAndroid) return false;
    var status = await Permission.sms.status;
    if (!status.isGranted && _isAppVisible()) status = await Permission.sms.request();
    if (!status.isGranted) return false;
    return SmsSender().sendSms(phoneNumber: number, message: message);
  }

  void _setStatus(String key, String value) {
    _statuses[key] = value;
    notifyListeners();
  }
}
