import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/app_localizations.dart';
import '../../shared/app_routes.dart';
import '../cart/cart_cubit.dart';
import 'orders_cubit.dart';
import 'orders_page.dart';

class ConfirmationPage extends StatelessWidget {
  const ConfirmationPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shortId = orderId.length <= 6 ? orderId : orderId.substring(0, 6);

    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Commande confirmée')),
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle,
                size: 96,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(tr(context, 'Merci pour votre commande !'),
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text('${tr(context, 'Référence :')} #${shortId.toUpperCase()}'),
              const SizedBox(height: 4),
              const Text(
                'Elle est en attente de confirmation par la boutique.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: () {
                  final navigator = Navigator.of(context);
                  final route = appRoute(
                    context.read<CartCubit>(),
                    context.read<OrdersCubit>(),
                    const OrdersPage(),
                  );
                  navigator.popUntil((r) => r.isFirst);
                  navigator.push(route);
                },
                child: Text(tr(context, 'Voir mes commandes')),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
                child: Text(tr(context, 'Continuer mes achats')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
