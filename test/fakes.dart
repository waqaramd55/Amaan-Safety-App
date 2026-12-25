import 'package:amaan/models/contact.dart';
import 'package:amaan/services/alert_service.dart';
import 'package:amaan/services/audio_service.dart';
import 'package:amaan/services/email_service.dart';
import 'package:amaan/services/location_service.dart';
import 'package:amaan/services/preferences_service.dart';
import 'package:amaan/services/protection_service.dart';
import 'package:geolocator/geolocator.dart';

class FakeAudio extends AudioService {
  final List<String> calls = [];
  @override
  Future<void> playAlarm() async => calls.add('alarm');
  @override
  Future<void> stopAlarm() async => calls.add('stop alarm');
  @override
  Future<void> startRecording() async => calls.add('record');
  @override
  Future<String?> stopRecording() async {
    calls.add('stop recording');
    return null;
  }
}

class FakeEmail extends EmailService {
  final List<String> sentTo = [];
  @override
  Future<bool> sendEmergencyEmail(String recipientEmail, String message) async {
    sentTo.add(recipientEmail);
    return true;
  }
}

class FakeLocation extends LocationService {
  @override
  Future<Position?> getCurrentLocation() async => null;
}

class FakePreferences extends PreferencesService {
  @override
  Future<List<Contact>> getContacts() async => [
        Contact(name: 'A', phoneNumber: '1', email: 'a@example.com'),
        Contact(name: 'B', phoneNumber: '2', email: ''),
      ];
}

class FakeProtection extends ProtectionService {
  final List<String> alerts = [];
  int cleared = 0;
  @override
  Future<void> showAlert({required String title, required String text, required String button}) async =>
      alerts.add(title);
  @override
  Future<void> clearAlert() async => cleared++;
}

class AlertHarness {
  AlertHarness({bool visible = true, bool smsWorks = true}) {
    service = AlertService(
      preferences: FakePreferences(),
      location: FakeLocation(),
      audio: audio,
      email: email,
      protection: protection,
      isAppVisible: () => visible,
      sendSms: (number, message) async {
        if (!smsWorks) throw Exception('no signal');
        smsTo.add(number);
        return true;
      },
    );
  }

  final audio = FakeAudio();
  final email = FakeEmail();
  final protection = FakeProtection();
  final List<String> smsTo = [];
  late final AlertService service;
}
