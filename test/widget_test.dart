import 'package:flutter_test/flutter_test.dart';
import 'package:minisouq/core/validators.dart';

void main() {
  group('Validators (UT-06)', () {
    test('email vide ou invalide renvoie un message', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('abc'), isNotNull);
      expect(Validators.email('a@b'), isNotNull);
    });

    test('email valide renvoie null', () {
      expect(Validators.email('test@example.com'), isNull);
    });

    test('mot de passe trop court renvoie un message', () {
      expect(Validators.password('1234567'), isNotNull);
    });

    test('mot de passe de 8 caractères est accepté', () {
      expect(Validators.password('12345678'), isNull);
    });

    test('nom trop court renvoie un message', () {
      expect(Validators.name('A'), isNotNull);
      expect(Validators.name('Ali'), isNull);
    });
  });
}
