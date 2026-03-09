import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageNotifier extends ValueNotifier<String> {
  LanguageNotifier._() : super('en');

  static final LanguageNotifier instance = LanguageNotifier._();

  static const String _key = 'app_language';

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    value = prefs.getString(_key) ?? 'en';
  }

  Future<void> setLanguage(String lang) async {
    value = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, lang);
  }

  bool get isSinhala => value == 'si';
}
