import '../orders/order.dart';

/// Résumé des ventes calculé à partir de la liste des commandes.
/// Fonction pure (sans Firebase) : facile à tester.
class SalesSummary {
  const SalesSummary({
    required this.orderCount,
    required this.activeCount,
    required this.cancelledCount,
    required this.revenue,
    required this.byStatus,
    required this.topProducts,
  });

  /// Nombre total de commandes.
  final int orderCount;

  /// Commandes non annulées.
  final int activeCount;
  final int cancelledCount;

  /// Chiffre d'affaires en centimes : commandes non annulées uniquement.
  final int revenue;
  final Map<OrderStatus, int> byStatus;

  /// Produits les plus vendus (quantité), du plus au moins vendu.
  final List<TopProduct> topProducts;

  int get averageBasket => activeCount == 0 ? 0 : revenue ~/ activeCount;

  factory SalesSummary.from(List<Order> orders, {int topN = 5}) {
    final byStatus = {for (final s in OrderStatus.values) s: 0};
    final qtyById = <String, int>{};
    final titleById = <String, String>{};
    var revenue = 0;
    var active = 0;

    for (final o in orders) {
      byStatus[o.status] = (byStatus[o.status] ?? 0) + 1;
      if (o.status == OrderStatus.cancelled) continue;
      active++;
      revenue += o.total;
      for (final i in o.items) {
        qtyById[i.productId] = (qtyById[i.productId] ?? 0) + i.qty;
        titleById[i.productId] = i.title;
      }
    }

    final top = qtyById.entries
        .map((e) => TopProduct(e.key, titleById[e.key] ?? e.key, e.value))
        .toList()
      ..sort((a, b) => b.qty.compareTo(a.qty));

    return SalesSummary(
      orderCount: orders.length,
      activeCount: active,
      cancelledCount: byStatus[OrderStatus.cancelled] ?? 0,
      revenue: revenue,
      byStatus: byStatus,
      topProducts: top.take(topN).toList(),
    );
  }
}

class TopProduct {
  const TopProduct(this.productId, this.title, this.qty);
  final String productId;
  final String title;
  final int qty;
}
