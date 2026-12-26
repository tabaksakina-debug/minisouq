import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLanguageCubit extends Cubit<Locale> {
  AppLanguageCubit(this._prefs) : super(_read(_prefs));

  static const _key = 'appLanguage';
  static const supportedLocales = [Locale('fr'), Locale('ar'), Locale('en')];
  final SharedPreferences _prefs;

  static Locale _read(SharedPreferences prefs) {
    final code = prefs.getString(_key) ?? 'fr';
    return supportedLocales.firstWhere(
      (locale) => locale.languageCode == code,
      orElse: () => const Locale('fr'),
    );
  }

  Future<void> setLanguage(String code) async {
    final locale = supportedLocales.firstWhere(
      (item) => item.languageCode == code,
      orElse: () => const Locale('fr'),
    );
    emit(locale);
    await _prefs.setString(_key, locale.languageCode);
  }
}
