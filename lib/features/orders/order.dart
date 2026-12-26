import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum OrderStatus {
  pending,
  confirmed,
  shipped,
  delivered,
  cancelled;

  static OrderStatus parse(String? s) => OrderStatus.values
      .firstWhere((e) => e.name == s, orElse: () => OrderStatus.pending);

  String get label => switch (this) {
        OrderStatus.pending => 'En attente',
        OrderStatus.confirmed => 'Confirmée',
        OrderStatus.shipped => 'Expédiée',
        OrderStatus.delivered => 'Livrée',
        OrderStatus.cancelled => 'Annulée',
      };
}

/// BR-05 : le statut ne peut avancer que d'un cran :
/// pending -> confirmed -> shipped -> delivered.
bool canAdvance(OrderStatus from, OrderStatus to) {
  switch (from) {
    case OrderStatus.pending:
      return to == OrderStatus.confirmed;
    case OrderStatus.confirmed:
      return to == OrderStatus.shipped;
    case OrderStatus.shipped:
      return to == OrderStatus.delivered;
    case OrderStatus.delivered:
    case OrderStatus.cancelled:
      return false;
  }
}

/// BR-04 : le client peut annuler uniquement tant que la commande est "pending".
bool canCustomerCancel(OrderStatus s) => s == OrderStatus.pending;

/// BR-04 : l'admin peut annuler jusqu'à "confirmed".
bool canAdminCancel(OrderStatus s) =>
    s == OrderStatus.pending || s == OrderStatus.confirmed;

class OrderItem extends Equatable {
  const OrderItem({
    required this.productId,
    required this.title,
    required this.price,
    required this.qty,
    this.imageUrl,
    this.size,
  });

  final String productId;
  final String title;

  /// Prix unitaire en centimes, copié au moment de la commande (BR-02).
  final int price;
  final int qty;
  final String? imageUrl;
  final String? size;

  int get lineTotal => price * qty;

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'title': title,
        'price': price,
        'qty': qty,
        'imageUrl': imageUrl,
        'size': size,
      };

  factory OrderItem.fromMap(Map<String, dynamic> m) => OrderItem(
        productId: (m['productId'] ?? '') as String,
        title: (m['title'] ?? '') as String,
        price: (m['price'] as num?)?.toInt() ?? 0,
        qty: (m['qty'] as num?)?.toInt() ?? 1,
        imageUrl: m['imageUrl'] as String?,
        size: m['size'] as String?,
      );

  @override
  List<Object?> get props => [productId, title, price, qty, imageUrl, size];
}

class Order extends Equatable {
  const Order({
    required this.id,
    required this.userId,
    required this.items,
    required this.total,
    required this.discount,
    required this.status,
    required this.paymentMethod,
    required this.city,
    required this.addressLine,
    required this.phone,
    this.createdAt,
  });

  final String id;
  final String userId;
  final List<OrderItem> items;

  /// Total en centimes.
  final int total;
  final int discount;
  final OrderStatus status;

  /// 'cod', 'cib' or 'edahabia'. Online methods require a payment gateway.
  final String paymentMethod;
  final String city;
  final String addressLine;
  final String phone;
  final DateTime? createdAt;

  String get shortId => id.length <= 6 ? id : id.substring(0, 6).toUpperCase();
  int get itemCount => items.fold(0, (s, i) => s + i.qty);

  String get paymentLabel => switch (paymentMethod) {
        'cib' => 'Carte CIB',
        'edahabia' => 'Carte Edahabia',
        _ => 'Paiement à la livraison',
      };

  factory Order.fromMap(String id, Map<String, dynamic> d) {
    final address = Map<String, dynamic>.from((d['address'] as Map?) ?? {});
    return Order(
      id: id,
      userId: (d['userId'] ?? '') as String,
      items: ((d['items'] as List?) ?? const [])
          .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      total: (d['total'] as num?)?.toInt() ?? 0,
      discount: (d['discount'] as num?)?.toInt() ?? 0,
      status: OrderStatus.parse(d['status'] as String?),
      paymentMethod: (d['paymentMethod'] ?? 'cod') as String,
      city: (address['city'] ?? '') as String,
      addressLine: (address['line'] ?? '') as String,
      phone: (d['phone'] ?? '') as String,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  @override
  List<Object?> get props =>
      [id, userId, items, total, discount, status, paymentMethod, createdAt];
}
