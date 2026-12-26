import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cart/cart_item.dart';
import 'order.dart';
import 'order_repository.dart';

enum OrdersStatus { loading, ready, error }

class OrdersState extends Equatable {
  const OrdersState({
    this.status = OrdersStatus.loading,
    this.orders = const [],
  });

  final OrdersStatus status;
  final List<Order> orders;

  @override
  List<Object?> get props => [status, orders];
}

/// Résultat d'une tentative de commande : soit un identifiant, soit un message.
class PlaceOrderResult {
  const PlaceOrderResult.success(this.orderId) : error = null;
  const PlaceOrderResult.failure(this.error) : orderId = null;

  final String? orderId;
  final String? error;
}

class OrdersCubit extends Cubit<OrdersState> {
  OrdersCubit(this._repo, this.uid) : super(const OrdersState());

  final OrderRepository _repo;
  final String uid;
  StreamSubscription<List<Order>>? _sub;

  void start() {
    _sub?.cancel();
    _sub = _repo.watchOrders(uid).listen(
      (orders) => emit(OrdersState(status: OrdersStatus.ready, orders: orders)),
      onError: (_) => emit(
        OrdersState(status: OrdersStatus.error, orders: state.orders),
      ),
    );
  }

  Future<PlaceOrderResult> placeOrder({
    required List<CartItem> items,
    required String city,
    required String addressLine,
    required String phone,
    required String paymentMethod,
  }) async {
    if (items.isEmpty) {
      return const PlaceOrderResult.failure('Votre panier est vide.');
    }
    try {
      final id = await _repo.placeOrder(
        userId: uid,
        items: items,
        city: city,
        addressLine: addressLine,
        phone: phone,
        paymentMethod: paymentMethod,
      );
      return PlaceOrderResult.success(id);
    } catch (e) {
      return PlaceOrderResult.failure(_message(e));
    }
  }

  /// Retourne un message d'erreur, ou null si l'annulation a réussi.
  Future<String?> cancel(String orderId) async {
    try {
      await _repo.cancelOrder(orderId);
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  String _message(Object e) {
    if (e is OrderException) return e.message;
    if (e is FirebaseException) {
      if (e.code == 'unavailable' || e.code == 'network-request-failed') {
        return 'Pas de connexion Internet. Réessayez.';
      }
      if (e.code == 'permission-denied') {
        return 'Accès refusé par les règles Firestore.';
      }
    }
    return 'Une erreur est survenue. Réessayez.';
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
