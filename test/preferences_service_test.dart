import 'package:amaan/services/preferences_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final service = PreferencesService();

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<String?> plainText() async =>
      (await SharedPreferences.getInstance()).getString('smtp_password');

  test('the email password is not saved as plain text', () async {
    SharedPreferences.setMockInitialValues({});
    await service.saveSmtpSettings('me@example.com', 'secret');
    expect(await plainText(), isNull);
    expect(await service.getSmtpPassword(), 'secret');
  });

  test('a password from an older version is moved to encrypted storage', () async {
    SharedPreferences.setMockInitialValues({'smtp_password': 'old secret'});
    expect(await service.getSmtpPassword(), 'old secret');
    expect(await plainText(), isNull);
    expect(await const FlutterSecureStorage().read(key: 'smtp_password'), 'old secret');
  });

  test('an empty password is removed', () async {
    SharedPreferences.setMockInitialValues({});
    await service.saveSmtpSettings('me@example.com', 'secret');
    await service.saveSmtpSettings('me@example.com', '');
    expect(await service.getSmtpPassword(), isNull);
  });

  test('the alarm sound is included in the app', () async {
    final alarm = await rootBundle.load('assets/alarm.mp3');
    expect(alarm.lengthInBytes, greaterThan(10000));
  });
}
