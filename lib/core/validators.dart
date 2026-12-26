class Validators {
  static String? email(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Email obligatoire';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s);
    return ok ? null : 'Email invalide';
  }

  static String? password(String? v) {
    if ((v ?? '').length < 8) return 'Minimum 8 caractères';
    return null;
  }

  static String? name(String? v) {
    if ((v ?? '').trim().length < 2) return 'Nom obligatoire';
    return null;
  }

  /// Champ texte obligatoire (au moins 2 caractères).
  static String? notEmpty(String? v, String label) {
    if ((v ?? '').trim().length < 2) return '$label obligatoire';
    return null;
  }

  /// Numéro de téléphone : entre 9 et 13 chiffres (espaces et + acceptés).
  static String? phone(String? v) {
    final digits = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 9 || digits.length > 13) {
      return 'Numéro de téléphone invalide';
    }
    return null;
  }
}
