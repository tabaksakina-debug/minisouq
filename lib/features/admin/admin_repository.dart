import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../catalog/product.dart';
import '../orders/order.dart';
import '../orders/order_repository.dart' show OrderException;

/// Accès Firestore réservé à l'administrateur.
class AdminRepository {
  AdminRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  // ---------------------------------------------------------------- Produits

  /// Tous les produits (actifs ET désactivés), en direct, triés par titre.
  Stream<List<Product>> watchProducts() {
    return _db.collection('products').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => Product.fromMap(d.id, d.data()))
          .toList();
      list.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
      return list;
    });
  }

  /// Crée (id == null) ou modifie un produit. Le prix est en centimes.
  Future<void> saveProduct({
    String? id,
    required String title,
    required String description,
    required int price,
    required String categoryId,
    required List<String> imageUrls,
    required int stock,
    required bool isActive,
    List<String> availableSizes = const [],
  }) async {
    final data = <String, dynamic>{
      'title': title,
      'titleLower': title.toLowerCase(),
      'description': description,
      'price': price,
      'categoryId': categoryId,
      'imageUrls': imageUrls,
      'availableSizes': availableSizes,
      'stock': stock,
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (id == null) {
      // Nouveau produit : valeurs de départ
      await _db.collection('products').add({
        ...data,
        'ratingAvg': 0,
        'ratingCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      // update() ne touche pas aux champs absents (ratingAvg, createdAt...)
      await _db.collection('products').doc(id).update(data);
    }
  }

  Future<void> setActive(String id, bool value) {
    return _db.collection('products').doc(id).update({
      'isActive': value,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Supprime le produit et ses avis, puis garde un marqueur privé pour que
  /// l'action de seed des démos ne recrée pas ce produit.
  Future<void> deleteProduct(String id) async {
    final productRef = _db.collection('products').doc(id);
    final reviews = productRef.collection('reviews');
    while (true) {
      final page = await reviews.limit(400).get();
      if (page.docs.isEmpty) break;
      final batch = _db.batch();
      for (final review in page.docs) {
        batch.delete(review.reference);
      }
      await batch.commit();
    }
    final deletedMarkersRef =
        _db.collection('categories').doc('_deletedProductMarkers');
    await _db.runTransaction((tx) async {
      await tx.get(deletedMarkersRef);
      tx.delete(productRef);
      tx.set(deletedMarkersRef, {
        'isActive': false,
        'deletedIds': FieldValue.arrayUnion([id]),
      }, SetOptions(merge: true));
    });
  }

  // --------------------------------------------------------------- Commandes

  /// Toutes les commandes, en direct, les plus récentes d'abord.
  Stream<List<Order>> watchAllOrders() {
    return _db.collection('orders').snapshots().map((snap) {
      final list = snap.docs.map((d) => Order.fromMap(d.id, d.data())).toList();
      final now = DateTime.now();
      list.sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
      return list;
    });
  }

  /// Change le statut d'une commande (BR-05 : un cran à la fois).
  /// Si [to] == cancelled (BR-04, admin : jusqu'à "confirmed"), le stock des
  /// produits est remis dans la même transaction.
  Future<void> updateStatus(String orderId, OrderStatus to) async {
    final orderRef = _db.collection('orders').doc(orderId);

    await _db.runTransaction((tx) async {
      final snap = await tx.get(orderRef);
      final data = snap.data();
      if (data == null) throw const OrderException('Commande introuvable.');

      final current = OrderStatus.parse(data['status'] as String?);

      if (to == OrderStatus.cancelled) {
        if (!canAdminCancel(current)) {
          throw const OrderException(
            'Une commande expédiée ou livrée ne peut plus être annulée.',
          );
        }
        final items = ((data['items'] as List?) ?? const [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        final qtyById = <String, int>{};
        for (final item in items) {
          final id = item['productId'] as String;
          final qty = (item['qty'] as num?)?.toInt() ?? 0;
          qtyById.update(id, (old) => old + qty, ifAbsent: () => qty);
        }
        final ids = qtyById.keys.toList();
        final refs = [for (final id in ids) _db.collection('products').doc(id)];
        // Firestore : toutes les lectures AVANT les écritures.
        final snaps = <DocumentSnapshot<Map<String, dynamic>>>[];
        for (final r in refs) {
          snaps.add(await tx.get(r));
        }
        for (var i = 0; i < refs.length; i++) {
          final p = snaps[i].data();
          if (p == null) continue;
          final stock = (p['stock'] as num?)?.toInt() ?? 0;
          tx.update(refs[i], {'stock': stock + qtyById[ids[i]]!});
        }
      } else if (!canAdvance(current, to)) {
        throw OrderException(
          'Passage impossible : ${current.label} → ${to.label}.',
        );
      }

      tx.update(orderRef, {
        'status': to.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
