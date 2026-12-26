import 'package:flutter_test/flutter_test.dart';
import 'package:minisouq/core/validators.dart';
import 'package:minisouq/features/orders/order.dart';

void main() {
  group('Règles de statut (UT-05, BR-05)', () {
    test('le statut avance d\'un seul cran à la fois', () {
      expect(canAdvance(OrderStatus.pending, OrderStatus.confirmed), true);
      expect(canAdvance(OrderStatus.confirmed, OrderStatus.shipped), true);
      expect(canAdvance(OrderStatus.shipped, OrderStatus.delivered), true);
    });

    test('pending -> shipped est refusé (saut d\'étape)', () {
      expect(canAdvance(OrderStatus.pending, OrderStatus.shipped), false);
      expect(canAdvance(OrderStatus.pending, OrderStatus.delivered), false);
      expect(canAdvance(OrderStatus.confirmed, OrderStatus.delivered), false);
    });

    test('on ne peut pas revenir en arrière', () {
      expect(canAdvance(OrderStatus.shipped, OrderStatus.confirmed), false);
      expect(canAdvance(OrderStatus.delivered, OrderStatus.shipped), false);
    });

    test('delivered et cancelled sont des états finaux', () {
      for (final to in OrderStatus.values) {
        expect(canAdvance(OrderStatus.delivered, to), false);
        expect(canAdvance(OrderStatus.cancelled, to), false);
      }
    });
  });

  group('Annulation (BR-04)', () {
    test('le client annule seulement une commande pending', () {
      expect(canCustomerCancel(OrderStatus.pending), true);
      expect(canCustomerCancel(OrderStatus.confirmed), false);
      expect(canCustomerCancel(OrderStatus.shipped), false);
    });

    test('l\'admin annule jusqu\'à confirmed', () {
      expect(canAdminCancel(OrderStatus.pending), true);
      expect(canAdminCancel(OrderStatus.confirmed), true);
      expect(canAdminCancel(OrderStatus.shipped), false);
      expect(canAdminCancel(OrderStatus.delivered), false);
    });
  });

  group('Order.fromMap', () {
    test('lit une commande Firestore', () {
      final o = Order.fromMap('abcdef123', {
        'userId': 'u1',
        'items': [
          {'productId': 'p', 'title': 'T', 'price': 450000, 'qty': 2},
        ],
        'total': 900000,
        'status': 'shipped',
        'paymentMethod': 'cod',
        'address': {'city': 'Oran', 'line': 'Rue 1'},
        'phone': '0550000000',
      });
      expect(o.status, OrderStatus.shipped);
      expect(o.itemCount, 2);
      expect(o.items.first.lineTotal, 900000);
      expect(o.city, 'Oran');
      expect(o.shortId, 'ABCDEF');
    });

    test('un statut inconnu devient pending', () {
      expect(OrderStatus.parse('???'), OrderStatus.pending);
      expect(OrderStatus.parse(null), OrderStatus.pending);
    });
  });

  group('Validators checkout', () {
    test('téléphone', () {
      expect(Validators.phone('0550123456'), isNull);
      expect(Validators.phone('+213 550 12 34 56'), isNull);
      expect(Validators.phone('123'), isNotNull);
      expect(Validators.phone(''), isNotNull);
    });

    test('champ obligatoire', () {
      expect(Validators.notEmpty('', 'Ville'), 'Ville obligatoire');
      expect(Validators.notEmpty('Oran', 'Ville'), isNull);
    });
  });
}
