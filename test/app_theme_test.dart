import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minisouq/core/app_theme.dart';

/// Rapport de contraste WCAG entre deux couleurs (1 = identiques, 21 = max).
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  for (final entry in {
    'clair': AppTheme.light(),
    'sombre': AppTheme.dark(),
  }.entries) {
    final cs = entry.value.colorScheme;
    final bg = entry.value.scaffoldBackgroundColor;

    test('thème ${entry.key} : texte lisible sur le fond et les cartes', () {
      expect(contrast(cs.onSurface, bg), greaterThanOrEqualTo(7));
      expect(contrast(cs.onSurface, cs.surface), greaterThanOrEqualTo(7));
      expect(contrast(cs.onSurfaceVariant, bg), greaterThanOrEqualTo(4.5));
      expect(contrast(cs.onSurfaceVariant, cs.surface),
          greaterThanOrEqualTo(4.5));
    });

    test('thème ${entry.key} : boutons, avatar et statuts lisibles', () {
      expect(contrast(cs.onPrimary, cs.primary), greaterThanOrEqualTo(4.5));
      expect(contrast(cs.onPrimaryContainer, cs.primaryContainer),
          greaterThanOrEqualTo(4.5));
      expect(contrast(cs.tertiary, cs.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(cs.error, cs.surface), greaterThanOrEqualTo(4.5));
    });

    test('thème ${entry.key} : ni noir pur ni blanc pur en fond', () {
      expect(bg, isNot(const Color(0xFF000000)));
      expect(bg, isNot(const Color(0xFFFFFFFF)));
    });
  }

  test('bandeaux fixes : texte clair lisible dans les deux thèmes', () {
    expect(contrast(AppTheme.onBrand, AppTheme.brand),
        greaterThanOrEqualTo(7));
    expect(contrast(Colors.white, AppTheme.danger), greaterThanOrEqualTo(4.5));
  });
}
