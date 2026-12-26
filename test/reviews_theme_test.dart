import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minisouq/features/profile/theme_cubit.dart';
import 'package:minisouq/features/reviews/review.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('applyReview (moyenne des avis)', () {
    test('premier avis', () {
      final s = applyReview(avg: 0, count: 0, newRating: 4);
      expect(s.avg, 4.0);
      expect(s.count, 1);
    });

    test('deuxième avis : moyenne des deux', () {
      final s = applyReview(avg: 4.0, count: 1, newRating: 5);
      expect(s.avg, 4.5);
      expect(s.count, 2);
    });

    test('modification d\'un avis : le nombre ne change pas', () {
      // 5 et 3 -> moyenne 4.0 ; le client qui avait mis 3 passe à 5
      final s = applyReview(avg: 4.0, count: 2, oldRating: 3, newRating: 5);
      expect(s.avg, 5.0);
      expect(s.count, 2);
    });

    test('arrondi à 2 décimales', () {
      final s = applyReview(avg: 4.5, count: 2, newRating: 4); // 13 / 3
      expect(s.avg, 4.33);
      expect(s.count, 3);
    });
  });

  group('ThemeCubit', () {
    test('démarre en mode système', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      expect(ThemeCubit(prefs).state, ThemeMode.system);
    });

    test('mémorise le choix', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cubit = ThemeCubit(prefs);
      await cubit.setMode(ThemeMode.dark);
      expect(cubit.state, ThemeMode.dark);
      // Un nouveau cubit (= redémarrage de l'appli) relit la valeur.
      expect(ThemeCubit(prefs).state, ThemeMode.dark);
    });
  });
}
