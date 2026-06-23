import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _localeKey = 'app_locale';

final localeProvider = StateNotifierProvider<LocaleNotifier, Locale?>((ref) {
  return LocaleNotifier();
});

class LocaleNotifier extends StateNotifier<Locale?> {
  LocaleNotifier() : super(null) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_localeKey);
      if (code == null) {
        state = null; // System default
      } else {
        state = Locale(code);
      }
    } catch (e) {
      // Ignore
    }
  }

  Future<void> setLocale(Locale? locale) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (locale == null) {
        await prefs.remove(_localeKey);
        state = null;
      } else {
        await prefs.setString(_localeKey, locale.languageCode);
        state = locale;
      }
    } catch (e) {
      // Ignore
    }
  }

  bool get isSystem => state == null;
}
