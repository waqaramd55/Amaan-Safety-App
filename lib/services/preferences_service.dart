import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/contact.dart';
import 'dart:convert';

class PreferencesService {
  static const String _contactsKey = 'emergency_contacts';
  static const String _keywordKey = 'panic_keyword';
  static const String _smtpEmailKey = 'smtp_email';
  static const String _smtpPasswordKey = 'smtp_password';

  /// The email password is encrypted with a key held by the Android Keystore.
  static const FlutterSecureStorage _secure = FlutterSecureStorage();


  Future<void> saveContacts(List<Contact> contacts) async {
    final prefs = await SharedPreferences.getInstance();
    final String encodedData = json.encode(
      contacts.map((c) => c.toMap()).toList(),
    );
    await prefs.setString(_contactsKey, encodedData);
  }

  Future<List<Contact>> getContacts() async {
    final prefs = await SharedPreferences.getInstance();
    final String? encodedData = prefs.getString(_contactsKey);
    if (encodedData == null) return [];
    final List<dynamic> decodedData = json.decode(encodedData);
    return decodedData.map((item) => Contact.fromMap(item)).toList();
  }

  Future<void> saveKeyword(String keyword) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keywordKey, keyword.toLowerCase());
  }

  Future<String> getKeyword() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keywordKey) ?? 'help me';
  }

  Future<bool> isSetupComplete() async {
    final contacts = await getContacts();
    return contacts.isNotEmpty;
  }

  Future<void> saveSmtpSettings(String email, String password) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_smtpEmailKey, email);
    if (password.isEmpty) {
      await _secure.delete(key: _smtpPasswordKey);
    } else {
      await _secure.write(key: _smtpPasswordKey, value: password);
    }
    await prefs.remove(_smtpPasswordKey);
  }

  Future<String?> getSmtpEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_smtpEmailKey);
  }

  Future<String?> getSmtpPassword() async {
    final prefs = await SharedPreferences.getInstance();
    // Older versions saved the password as plain text.
    final plainText = prefs.getString(_smtpPasswordKey);
    try {
      if (plainText != null) {
        if (plainText.isNotEmpty) {
          await _secure.write(key: _smtpPasswordKey, value: plainText);
        }
        await prefs.remove(_smtpPasswordKey);
        return plainText;
      }
      return await _secure.read(key: _smtpPasswordKey);
    } catch (e) {
      debugPrint('Could not read the email password: $e');
      return plainText;
    }
  }
}
