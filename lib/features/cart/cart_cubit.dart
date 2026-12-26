import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../catalog/product.dart';
import 'cart_item.dart';
import 'cart_repository.dart';

enum CartResult { added, limitReached, outOfStock }

class CartState extends Equatable {
  const CartState(this.items, {this.loaded = true});

  final List<CartItem> items;
  final bool loaded;

  /// Total en centimes, calculé à partir des lignes (jamais stocké).
  int get subtotal => items.fold(0, (s, i) => s + i.price * i.qty);

  /// Nombre total d'unités (pour le badge de l'icône panier).
  int get itemCount => items.fold(0, (s, i) => s + i.qty);

  /// Quantité maximale de cette ligne après prise en compte des autres tailles.
  int maxQtyFor(CartItem item) {
    final otherSizesQty = items
        .where((line) => line.productId == item.productId && line.lineId != item.lineId)
        .fold<int>(0, (sum, line) => sum + line.qty);
    return max(0, item.stock - otherSizesQty);
  }

  bool get isEmpty => items.isEmpty;

  @override
  List<Object?> get props => [items, loaded];
}

class CartCubit extends Cubit<CartState> {
  CartCubit(this._repo) : super(const CartState(<CartItem>[], loaded: false));

  final CartRepository _repo;

  int _lineIndex(List<CartItem> items, String key) {
    final exact = items.indexWhere((item) => item.lineId == key);
    return exact >= 0 ? exact : items.indexWhere((item) => item.productId == key);
  }

  Future<void> load() async {
    try {
      final items = await _repo.load();
      if (isClosed) return;
      emit(CartState(items));
    } catch (_) {
      if (isClosed) return;
      emit(const CartState(<CartItem>[]));
    }
  }

  /// Ajoute une unité sans dépasser le stock total du produit.
  Future<CartResult> addItem(Product p, {String? size}) async {
    if (!p.inStock) return CartResult.outOfStock;

    final items = [...state.items];
    final productQty = items
        .where((item) => item.productId == p.id)
        .fold<int>(0, (sum, item) => sum + item.qty);
    for (var index = 0; index < items.length; index++) {
      if (items[index].productId == p.id) {
        items[index] = items[index].copyWith(stock: p.stock);
      }
    }
    if (productQty >= p.stock) {
      await _apply(items);
      return CartResult.limitReached;
    }
    final i = items.indexWhere((e) => e.productId == p.id && e.size == size);

    if (i == -1) {
      items.add(CartItem.fromProduct(p, size: size));
    } else {
      final current = items[i].copyWith(stock: p.stock);
      if (current.qty >= current.maxQty) {
        items[i] = current;
        await _apply(items);
        return CartResult.limitReached;
      }
      items[i] = current.copyWith(qty: current.qty + 1);
    }
    await _apply(items);
    return CartResult.added;
  }

  /// Change la quantité d'une ligne, bornée au stock restant toutes tailles confondues.
  Future<void> setQty(String lineId, int qty) async {
    final items = [...state.items];
    final i = _lineIndex(items, lineId);
    if (i == -1) return;
    final item = items[i];
    final upper = state.maxQtyFor(item);
    if (upper == 0) {
      items.removeWhere((line) => line.productId == item.productId);
      await _apply(items);
      return;
    }
    items[i] = item.copyWith(qty: max(1, min(qty, upper)));
    await _apply(items);
  }

  Future<void> increment(String lineId) {
    final i = _lineIndex(state.items, lineId);
    if (i == -1) return Future.value();
    return setQty(lineId, state.items[i].qty + 1);
  }

  Future<void> decrement(String lineId) {
    final i = _lineIndex(state.items, lineId);
    if (i == -1) return Future.value();
    return setQty(lineId, state.items[i].qty - 1);
  }

  Future<void> remove(String lineId) => _apply(state.items
      .where((e) => e.lineId != lineId && e.productId != lineId)
      .toList());

  Future<void> clear() => _apply(<CartItem>[]);

  Future<void> _apply(List<CartItem> items) async {
    emit(CartState(items));
    try {
      await _repo.save(items);
    } catch (_) {
      // Le panier à l'écran reste valide même si la sauvegarde échoue.
    }
  }
}
