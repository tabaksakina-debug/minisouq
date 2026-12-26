import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/format.dart';
import '../../core/app_localizations.dart';
import '../../shared/app_routes.dart';
import 'order.dart';
import 'order_details_page.dart';
import 'orders_cubit.dart';

Color statusColor(OrderStatus s) => switch (s) {
      OrderStatus.pending => Colors.orange,
      OrderStatus.confirmed => Colors.blue,
      OrderStatus.shipped => Colors.purple,
      OrderStatus.delivered => Colors.green,
      OrderStatus.cancelled => Colors.red,
    };

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Chip(
      label: Text(tr(context, status.label)),
      labelStyle: TextStyle(color: color, fontWeight: FontWeight.w600),
      backgroundColor: color.withAlpha(30),
      side: BorderSide(color: color.withAlpha(120)),
      visualDensity: VisualDensity.compact,
    );
  }
}

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Mes commandes'))),
      body: BlocBuilder<OrdersCubit, OrdersState>(
        builder: (context, state) {
          if (state.status == OrdersStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == OrdersStatus.error && state.orders.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tr(context, 'Impossible de charger vos commandes.'),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: context.read<OrdersCubit>().start,
                      child: Text(tr(context, 'Réessayer')),
                    ),
                  ],
                ),
              ),
            );
          }
          if (state.orders.isEmpty) {
            return Center(child: Text(tr(context, 'Vous n\'avez pas encore de commande.')));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: state.orders.length,
            itemBuilder: (context, i) {
              final o = state.orders[i];
              return Card(
                child: ListTile(
                  onTap: () => context.pushApp(OrderDetailsPage(orderId: o.id)),
                  title: Text('${tr(context, 'Commande')} #${o.shortId}'),
                  subtitle: Text(
                    '${o.createdAt == null ? 'À l\'instant' : formatDate(o.createdAt!)}'
                    '\n${o.itemCount} article(s) · ${formatPrice(o.total)}',
                  ),
                  isThreeLine: true,
                  trailing: StatusChip(status: o.status),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
