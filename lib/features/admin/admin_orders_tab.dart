import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/format.dart';
import '../../core/app_localizations.dart';
import '../../shared/product_image.dart';
import '../orders/order.dart';
import '../orders/orders_page.dart' show StatusChip;
import 'admin_cubit.dart';

/// Statut suivant dans le cycle (BR-05), ou null si la commande est terminée.
OrderStatus? nextStatus(OrderStatus s) => switch (s) {
      OrderStatus.pending => OrderStatus.confirmed,
      OrderStatus.confirmed => OrderStatus.shipped,
      OrderStatus.shipped => OrderStatus.delivered,
      OrderStatus.delivered || OrderStatus.cancelled => null,
    };

class AdminOrdersTab extends StatefulWidget {
  const AdminOrdersTab({super.key, this.excludeUserId});

  /// Optionally hides orders placed by the signed-in administrator account.
  final String? excludeUserId;

  @override
  State<AdminOrdersTab> createState() => _AdminOrdersTabState();
}

class _AdminOrdersTabState extends State<AdminOrdersTab> {
  OrderStatus? _filter; // null = toutes

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AdminCubit, AdminState>(
      builder: (context, state) {
        if (!state.ordersLoaded) {
          return const Center(child: CircularProgressIndicator());
        }
        final customerOrders = state.orders
            .where((o) => o.userId != widget.excludeUserId)
            .toList();
        final orders = _filter == null
            ? customerOrders
            : customerOrders.where((o) => o.status == _filter).toList();

        return Column(
          children: [
            SizedBox(
              height: 56,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _chip(tr(context, 'Toutes'), _filter == null, () {
                    setState(() => _filter = null);
                  }),
                  for (final s in OrderStatus.values)
                    _chip(tr(context, s.label), _filter == s, () {
                      setState(() => _filter = s);
                    }),
                ],
              ),
            ),
            Expanded(
              child: orders.isEmpty
                  ? Center(child: Text(tr(context, 'Aucune commande')))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                      itemCount: orders.length,
                      itemBuilder: (context, i) =>
                          _AdminOrderCard(order: orders[i]),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Center(
          child: ChoiceChip(
            label: Text(label),
            selected: selected,
            onSelected: (_) => onTap(),
          ),
        ),
      );
}

class _AdminOrderCard extends StatelessWidget {
  const _AdminOrderCard({required this.order});
  final Order order;

  Future<void> _change(
    BuildContext context,
    OrderStatus to, {
    bool confirm = false,
  }) async {
    final cubit = context.read<AdminCubit>();
    final messenger = ScaffoldMessenger.of(context);

    if (confirm) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(tr(ctx, 'Annuler la commande ?')),
          content: const Text(
              'Le stock des produits sera remis. Cette action est définitive.'),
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
    }

    final error = await cubit.setStatus(order.id, to);
    if (!context.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(error ?? '${tr(context, 'Commande')} #${order.shortId} : ${tr(context, to.label)}'),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final next = nextStatus(order.status);
    final date = order.createdAt == null ? '' : formatDate(order.createdAt!);

    return Card(
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text('#${order.shortId} · ${formatPrice(order.total)}'),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              StatusChip(status: order.status),
              const SizedBox(width: 8),
              Flexible(child: Text(date, overflow: TextOverflow.ellipsis)),
            ],
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final i in order.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Expanded(child: Text('${i.qty} × ${i.title}')),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: ProductImage(url: i.imageUrl),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(formatPrice(i.lineTotal)),
                ],
              ),
            ),
          const Divider(),
          Text('${tr(context, 'Client :')} ${order.userId}',
              style: Theme.of(context).textTheme.bodySmall),
          Text('${tr(context, 'Adresse :')} ${order.addressLine}, ${order.city}'),
          Text('Téléphone : ${order.phone}'),
          Text('${tr(context, 'Paiement :')} ${tr(context, order.paymentLabel)}'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (next != null)
                FilledButton.icon(
                  onPressed: () => _change(context, next),
                  icon: const Icon(Icons.arrow_forward),
                  label: Text('${tr(context, 'Marquer :')} ${tr(context, next.label)}'),
                ),
              if (canAdminCancel(order.status))
                OutlinedButton.icon(
                  onPressed: () =>
                      _change(context, OrderStatus.cancelled, confirm: true),
                  icon: const Icon(Icons.cancel_outlined),
                  label: Text(tr(context, 'Annuler')),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
