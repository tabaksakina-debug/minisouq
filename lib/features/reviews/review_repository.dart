import 'package:cloud_firestore/cloud_firestore.dart';

import '../orders/order.dart' as order_model;
import '../orders/order_repository.dart' show OrderException;
import 'review.dart';

class ReviewRepository {
  ReviewRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Avis d'un produit, en direct, les plus récents d'abord.
  Stream<List<Review>> watchReviews(String productId) {
    return _db
        .collection('products')
        .doc(productId)
        .collection('reviews')
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => Review.fromMap(d.data())).toList();
      final now = DateTime.now();
      list.sort(
        (a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now),
      );
      return list;
    });
  }

  /// Un client ne peut noter que les produits qu'il a reçus
  /// (au moins une commande "livrée" qui contient le produit).
  Future<bool> hasReceived(String userId, String productId) async {
    final snap = await _db
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .get();
    for (final d in snap.docs) {
      final o = order_model.Order.fromMap(d.id, d.data());
      if (o.status == order_model.OrderStatus.delivered &&
          o.items.any((i) => i.productId == productId)) {
        return true;
      }
    }
    return false;
  }

  /// Un avis par client et par produit (l'id du document = l'id du client) :
  /// un nouvel envoi MODIFIE l'avis existant. La moyenne du produit est mise
  /// à jour dans la même transaction.
  Future<void> submit({
    required String productId,
    required String userId,
    required String userName,
    required int rating,
    required String comment,
  }) async {
    if (rating < 1 || rating > 5) {
      throw const OrderException('Choisissez une note de 1 à 5 étoiles.');
    }
    final productRef = _db.collection('products').doc(productId);
    final reviewRef = productRef.collection('reviews').doc(userId);

    await _db.runTransaction((tx) async {
      // Lectures d'abord, écritures ensuite.
      final productSnap = await tx.get(productRef);
      final reviewSnap = await tx.get(reviewRef);
      final product = productSnap.data();
      if (product == null) {
        throw const OrderException('Produit introuvable.');
      }
      final old = reviewSnap.data();

      final stats = applyReview(
        avg: (product['ratingAvg'] as num?)?.toDouble() ?? 0,
        count: (product['ratingCount'] as num?)?.toInt() ?? 0,
        oldRating: (old?['rating'] as num?)?.toInt(),
        newRating: rating,
      );

      tx.set(reviewRef, {
        'userId': userId,
        'userName': userName,
        'rating': rating,
        'comment': comment,
        'createdAt': old?['createdAt'] ?? FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.update(productRef, {
        'ratingAvg': stats.avg,
        'ratingCount': stats.count,
      });
    });
  }
}
