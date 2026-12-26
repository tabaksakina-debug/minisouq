import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../catalog/product.dart';
import '../orders/order.dart';
import '../orders/order_repository.dart' show OrderException;
import 'admin_repository.dart';
import 'sales_summary.dart';

class AdminState extends Equatable {
  const AdminState({
    this.products = const [],
    this.orders = const [],
    this.productsLoaded = false,
    this.ordersLoaded = false,
    this.error,
  });

  final List<Product> products;
  final List<Order> orders;
  final bool productsLoaded;
  final bool ordersLoaded;
  final String? error;

  SalesSummary get summary => SalesSummary.from(orders);

  AdminState copyWith({
    List<Product>? products,
    List<Order>? orders,
    bool? productsLoaded,
    bool? ordersLoaded,
    String? error,
    bool clearError = false,
  }) =>
      AdminState(
        products: products ?? this.products,
        orders: orders ?? this.orders,
        productsLoaded: productsLoaded ?? this.productsLoaded,
        ordersLoaded: ordersLoaded ?? this.ordersLoaded,
        error: clearError ? null : (error ?? this.error),
      );

  @override
  List<Object?> get props =>
      [products, orders, productsLoaded, ordersLoaded, error];
}

class AdminCubit extends Cubit<AdminState> {
  AdminCubit(this._repo) : super(const AdminState());

  final AdminRepository _repo;
  StreamSubscription<List<Product>>? _productsSub;
  StreamSubscription<List<Order>>? _ordersSub;

  void start() {
    _productsSub?.cancel();
    _ordersSub?.cancel();
    _productsSub = _repo.watchProducts().listen(
      (list) => emit(state.copyWith(
        products: list,
        productsLoaded: true,
        clearError: true,
      )),
      onError: (Object e) => emit(state.copyWith(
        productsLoaded: true,
        error: 'Impossible de charger les produits.',
      )),
    );
    _ordersSub = _repo.watchAllOrders().listen(
      (list) => emit(state.copyWith(
        orders: list,
        ordersLoaded: true,
        clearError: true,
      )),
      onError: (Object e) => emit(state.copyWith(
        ordersLoaded: true,
        error: 'Impossible de charger les commandes.',
      )),
    );
  }

  /// Retourne null si tout s'est bien passé, sinon un message d'erreur.
  Future<String?> saveProduct({
    String? id,
    required String title,
    required String description,
    required int price,
    required String categoryId,
    required List<String> imageUrls,
    required int stock,
    required bool isActive,
    List<String> availableSizes = const [],
  }) =>
      _run(() => _repo.saveProduct(
            id: id,
            title: title,
            description: description,
            price: price,
            categoryId: categoryId,
            imageUrls: imageUrls,
            stock: stock,
            isActive: isActive,
            availableSizes: availableSizes,
          ));

  Future<String?> setActive(String id, bool value) =>
      _run(() => _repo.setActive(id, value));

  Future<String?> deleteProduct(String id) =>
      _run(() => _repo.deleteProduct(id));

  Future<String?> setStatus(String orderId, OrderStatus to) =>
      _run(() => _repo.updateStatus(orderId, to));

  Future<String?> _run(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } on OrderException catch (e) {
      return e.message;
    } on FirebaseException catch (e) {
      return e.code == 'permission-denied'
          ? 'Action refusée : vérifiez que ce compte est administrateur.'
          : 'Erreur Firebase (${e.code}).';
    } catch (_) {
      return 'Une erreur est survenue. Réessayez.';
    }
  }

  @override
  Future<void> close() {
    _productsSub?.cancel();
    _ordersSub?.cancel();
    return super.close();
  }
}
