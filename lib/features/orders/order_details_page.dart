import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/format.dart';
import '../../core/app_localizations.dart';
import '../../shared/product_image.dart';
import 'order.dart';
import 'orders_cubit.dart';
import 'orders_page.dart';

class OrderDetailsPage extends StatelessWidget {
  const OrderDetailsPage({super.key, required this.orderId});

  final String orderId;

  Future<void> _cancel(BuildContext context, Order order) async {
    final cubit = context.read<OrdersCubit>();
    final messenger = ScaffoldMessenger.of(context);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(ctx, 'Annuler la commande ?')),
        content: Text(tr(ctx, 'Les articles seront remis en stock. Cette action est définitive.')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr(ctx, 'Non')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr(ctx, 'Oui, annuler')),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final error = await cubit.cancel(order.id);
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(content: Text(error ?? tr(context, 'Commande annulée'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<OrdersCubit, OrdersState>(
      builder: (context, state) {
        final matches = state.orders.whereType<Order>().where(
          (o) => o.id == orderId,
        );
        if (matches.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: Text(tr(context, 'Commande'))),
            body: Center(child: Text(tr(context, 'Commande introuvable.'))),
          );
        }
        final order = matches.first;

        return Scaffold(
          appBar: AppBar(title: Text('${tr(context, 'Commande')} #${order.shortId}')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  StatusChip(status: order.status),
                  const Spacer(),
                  if (order.createdAt != null)
                    Text(formatDate(order.createdAt!)),
                ],
              ),
              const SizedBox(height: 16),
              _Timeline(status: order.status),
              const SizedBox(height: 16),
              Text(tr(context, 'Articles'), style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final item in order.items)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: SizedBox(
                    width: 56,
                    height: 56,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: ProductImage(url: item.imageUrl),
                    ),
                  ),
                  title: Text(item.title, maxLines: 2),
                  subtitle: Text('${item.qty} × ${formatPrice(item.price)}${item.size == null ? '' : ' · ${tr(context, 'Taille :')} ${item.size}'}'),
                  trailing: Text(formatPrice(item.lineTotal)),
                ),
              const Divider(height: 24),
              Row(
                children: [
                  Text(tr(context, 'Total'), style: theme.textTheme.titleMedium),
                  const Spacer(),
                  Text(
                    formatPrice(order.total),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(tr(context, 'Livraison'), style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text('${order.addressLine}, ${order.city}'),
              Text('${tr(context, 'Téléphone :')} ${order.phone}'),
              const SizedBox(height: 12),
              Text(tr(context, 'Paiement'), style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(order.paymentLabel),
              const SizedBox(height: 24),
              if (canCustomerCancel(order.status))
                OutlinedButton.icon(
                  onPressed: () => _cancel(context, order),
                  icon: const Icon(Icons.cancel_outlined),
                  label: Text(tr(context, 'Annuler la commande')),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Suivi visuel : En attente -> Confirmée -> Expédiée -> Livrée.
class _Timeline extends StatelessWidget {
  const _Timeline({required this.status});

  final OrderStatus status;

  static const _steps = [
    OrderStatus.pending,
    OrderStatus.confirmed,
    OrderStatus.shipped,
    OrderStatus.delivered,
  ];

  @override
  Widget build(BuildContext context) {
    if (status == OrderStatus.cancelled) {
      return Row(
        children: [
          Icon(Icons.cancel, color: Colors.red),
          SizedBox(width: 8),
                Text(tr(context, 'Cette commande a été annulée.')),
        ],
      );
    }
    final current = _steps.indexOf(status);
    final theme = Theme.of(context);

    return Row(
      children: [
        for (var i = 0; i < _steps.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                Icon(
                  i <= current
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: i <= current
                      ? theme.colorScheme.primary
                      : theme.disabledColor,
                ),
                const SizedBox(height: 4),
                Text(
                  _steps[i].label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
