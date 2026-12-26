import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/cart/cart_cubit.dart';
import '../features/orders/orders_cubit.dart';

/// Crée une route qui transmet le panier et les commandes à la nouvelle page.
/// (Une page ouverte avec Navigator.push n'est pas dans l'arbre des
/// BlocProvider de l'accueil : il faut lui repasser les cubits.)
Route<T> appRoute<T>(CartCubit cart, OrdersCubit orders, Widget page) {
  return MaterialPageRoute<T>(
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider<CartCubit>.value(value: cart),
        BlocProvider<OrdersCubit>.value(value: orders),
      ],
      child: page,
    ),
  );
}

extension AppNavigation on BuildContext {
  /// context.pushApp(const CartPage()) : ouvre une page avec les cubits.
  Future<T?> pushApp<T>(Widget page) {
    return Navigator.of(this).push<T>(
      appRoute<T>(read<CartCubit>(), read<OrdersCubit>(), page),
    );
  }
}
