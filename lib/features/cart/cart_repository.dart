import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'cart_item.dart';

/// Contrat du dépôt du panier : le Cubit ne connaît que cette interface,
/// ce qui permet de la remplacer par un faux dépôt dans les tests.
abstract class CartRepository {
  Future<List<CartItem>> load();
  Future<void> save(List<CartItem> items);
}

/// Panier stocké localement dans Hive (ouverture instantanée, fonctionne
/// hors ligne) et recopié dans Firestore : carts/{uid}/items/{productId}.
class CartRepositoryImpl implements CartRepository {
  CartRepositoryImpl({required this.uid, FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  static const boxName = 'cart';

  final String uid;
  final FirebaseFirestore _db;

  Box<String> get _box => Hive.box<String>(boxName);

  CollectionReference<Map<String, dynamic>> get _remote =>
      _db.collection('carts').doc(uid).collection('items');

  @override
  Future<List<CartItem>> load() async {
    final raw = _box.get(uid);
    if (raw != null) {
      return _decode(raw);
    }
    // Rien en local (nouvel appareil) : on essaie de récupérer la copie Firestore.
    try {
      final snap = await _remote.get();
      final items = snap.docs.map((d) => CartItem.fromMap(d.data())).toList();
      await _box.put(uid, _encode(items));
      return items;
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> save(List<CartItem> items) async {
    await _box.put(uid, _encode(items));
    // Copie distante "au mieux" : si le réseau est coupé, l'erreur est ignorée
    // et le panier local reste la référence.
    unawaited(_syncRemote(items).catchError((_) {}));
  }

  Future<void> _syncRemote(List<CartItem> items) async {
    final existing = await _remote.get();
    final keep = items.map((e) => e.productId).toSet();
    final batch = _db.batch();
    for (final doc in existing.docs) {
      if (!keep.contains(doc.id)) batch.delete(doc.reference);
    }
    for (final item in items) {
      batch.set(_remote.doc(item.productId), {
        ...item.toMap(),
        'priceSnapshot': item.price,
        'addedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  String _encode(List<CartItem> items) =>
      jsonEncode(items.map((e) => e.toMap()).toList());

  List<CartItem> _decode(String raw) {
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => CartItem.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }
}
