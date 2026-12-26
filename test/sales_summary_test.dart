import 'package:flutter_test/flutter_test.dart';
import 'package:minisouq/features/admin/sales_summary.dart';
import 'package:minisouq/features/orders/order.dart';

Order _order(
  String id,
  OrderStatus status,
  List<OrderItem> items,
) =>
    Order(
      id: id,
      userId: 'u1',
      items: items,
      total: items.fold(0, (s, i) => s + i.lineTotal),
      discount: 0,
      status: status,
      paymentMethod: 'cod',
      city: 'Alger',
      addressLine: 'Rue 1',
      phone: '0555123456',
    );

OrderItem _item(String id, int price, int qty) =>
    OrderItem(productId: id, title: 'Produit $id', price: price, qty: qty);

void main() {
  group('SalesSummary', () {
    test('liste vide : tout est à zéro', () {
      final s = SalesSummary.from(const []);
      expect(s.orderCount, 0);
      expect(s.revenue, 0);
      expect(s.averageBasket, 0);
      expect(s.topProducts, isEmpty);
    });

    test('le chiffre d\'affaires exclut les commandes annulées', () {
      final s = SalesSummary.from([
        _order('a', OrderStatus.delivered, [_item('p1', 1000, 2)]), // 2000
        _order('b', OrderStatus.pending, [_item('p2', 500, 1)]), // 500
        _order('c', OrderStatus.cancelled, [_item('p1', 1000, 5)]), // ignorée
      ]);
      expect(s.orderCount, 3);
      expect(s.activeCount, 2);
      expect(s.cancelledCount, 1);
      expect(s.revenue, 2500);
      expect(s.averageBasket, 1250);
      expect(s.byStatus[OrderStatus.delivered], 1);
      expect(s.byStatus[OrderStatus.cancelled], 1);
    });

    test('produits les plus vendus triés par quantité', () {
      final s = SalesSummary.from([
        _order('a', OrderStatus.confirmed,
            [_item('p1', 100, 1), _item('p2', 100, 4)]),
        _order('b', OrderStatus.shipped, [_item('p1', 100, 2)]),
      ]);
      expect(s.topProducts.first.productId, 'p2');
      expect(s.topProducts.first.qty, 4);
      expect(s.topProducts[1].productId, 'p1');
      expect(s.topProducts[1].qty, 3);
    });
  });
}
