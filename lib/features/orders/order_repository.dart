import 'package:cloud_firestore/cloud_firestore.dart';

import '../cart/cart_item.dart';
import 'order.dart' as order_model;

class OrderException implements Exception {
  const OrderException(this.message);
  final String message;

  @override
  String toString() => message;
}

class OutOfStockException extends OrderException {
  OutOfStockException(String title)
      : super('Stock insuffisant pour "$title". Modifiez votre panier.');
}

class OrderRepository {
  OrderRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Passe la commande dans UNE transaction Firestore (BR-01) :
  /// 1. lit tous les produits (Firestore impose de lire avant d'écrire),
  /// 2. vérifie le stock de chaque ligne,
  /// 3. diminue le stock et crée la commande.
  /// Si un produit manque, rien n'est écrit et le panier reste intact.
  /// Les prix viennent des produits (pas du panier) pour éviter toute
  /// triche côté client, et sont copiés dans la commande (BR-02).
  Future<String> placeOrder({
    required String userId,
    required List<CartItem> items,
    required String city,
    required String addressLine,
    required String phone,
    required String paymentMethod,
  }) {
    final productIds = items.map((i) => i.productId).toSet().toList();
    final refs = [for (final id in productIds) _db.collection('products').doc(id)];

    return _db.runTransaction<String>((tx) async {
      final snaps = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final ref in refs) {
        snaps.add(await tx.get(ref));
      }

      final dataById = <String, Map<String, dynamic>>{};
      for (var i = 0; i < productIds.length; i++) {
        final data = snaps[i].data();
        if (data != null) dataById[productIds[i]] = data;
      }
      final qtyById = <String, int>{};
      for (final item in items) {
        qtyById.update(item.productId, (qty) => qty + item.qty, ifAbsent: () => item.qty);
      }
      final orderItems = <order_model.OrderItem>[];
      final newStocks = <String, int>{};
      var total = 0;

      for (final cartItem in items) {
        final data = dataById[cartItem.productId];
        if (data == null || data['isActive'] == false) {
          throw OrderException(
            '"${cartItem.title}" n\'est plus disponible. Retirez-le du panier.',
          );
        }
        final stock = (data['stock'] as num?)?.toInt() ?? 0;
        if (stock < (qtyById[cartItem.productId] ?? cartItem.qty)) {
          throw OutOfStockException(cartItem.title);
        }
        final price = (data['price'] as num?)?.toInt() ?? cartItem.price;
        final images = (data['imageUrls'] as List?) ?? const [];

        orderItems.add(order_model.OrderItem(
          productId: cartItem.productId,
          title: (data['title'] ?? cartItem.title) as String,
          price: price,
          qty: cartItem.qty,
          imageUrl: images.isEmpty ? cartItem.imageUrl : images.first as String,
          size: cartItem.size,
        ));
        newStocks[cartItem.productId] = stock - (qtyById[cartItem.productId] ?? cartItem.qty);
        total += price * cartItem.qty;
      }

      for (var i = 0; i < refs.length; i++) {
        tx.update(refs[i], {'stock': newStocks[productIds[i]]});
      }

      final orderRef = _db.collection('orders').doc();
      tx.set(orderRef, {
        'userId': userId,
        'items': orderItems.map((e) => e.toMap()).toList(),
        'total': total,
        'discount': 0,
        'status': order_model.OrderStatus.pending.name,
        'paymentMethod': paymentMethod,
        'address': {'city': city, 'line': addressLine},
        'phone': phone,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return orderRef.id;
    });
  }

  /// Commandes du client, mises à jour en direct (le statut change quand
  /// l'admin le modifie). Le tri se fait ici pour éviter un index composite.
  Stream<List<order_model.Order>> watchOrders(String userId) {
    return _db
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final list =
            snap.docs
              .map((d) => order_model.Order.fromMap(d.id, d.data()))
              .toList();
      final now = DateTime.now();
      list.sort(
        (a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now),
      );
      return list;
    });
  }

  /// Annulation par le client (BR-04) : seulement si "pending", et le stock
  /// est remis, dans la même transaction.
  Future<void> cancelOrder(String orderId) async {
    final orderRef = _db.collection('orders').doc(orderId);

    await _db.runTransaction((tx) async {
      final snap = await tx.get(orderRef);
      final data = snap.data();
      if (data == null) {
        throw const OrderException('Commande introuvable.');
      }
      final status = order_model.OrderStatus.parse(data['status'] as String?);
      if (!order_model.canCustomerCancel(status)) {
        throw const OrderException('Cette commande ne peut plus être annulée.');
      }

      final items = ((data['items'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final qtyByProduct = <String, int>{};
      for (final item in items) {
        final id = item['productId'] as String;
        final qty = (item['qty'] as num?)?.toInt() ?? 0;
        qtyByProduct.update(id, (current) => current + qty, ifAbsent: () => qty);
      }
      final productIds = qtyByProduct.keys.toList();
      final refs = [
        for (final id in productIds) _db.collection('products').doc(id),
      ];

      final snaps = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final ref in refs) {
        snaps.add(await tx.get(ref));
      }

      for (var i = 0; i < refs.length; i++) {
        final productData = snaps[i].data();
        if (productData == null) continue;
        final stock = (productData['stock'] as num?)?.toInt() ?? 0;
        tx.update(refs[i], {'stock': stock + qtyByProduct[productIds[i]]!});
      }

      tx.update(orderRef, {
        'status': order_model.OrderStatus.cancelled.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
