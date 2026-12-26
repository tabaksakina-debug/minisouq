import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/format.dart';
import '../../core/app_localizations.dart';
import '../../shared/app_routes.dart';
import '../../shared/product_image.dart';
import '../orders/checkout_page.dart';
import 'cart_cubit.dart';
import 'cart_item.dart';

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CartCubit>();
    return BlocBuilder<CartCubit, CartState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: Text(tr(context, 'Mon panier')),
          ),
          body: _body(context, state, cubit),
          bottomNavigationBar: state.isEmpty ? null : _TotalBar(state: state),
        );
      },
    );
  }

  Widget _body(BuildContext context, CartState state, CartCubit cubit) {
    if (!state.loaded) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shopping_cart_outlined, size: 64),
              const SizedBox(height: 12),
              Text(tr(context, 'Votre panier est vide.')),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(tr(context, 'Voir les produits')),
              ),
            ],
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: state.items.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) => _CartTile(
        item: state.items[i],
        maxQty: state.maxQtyFor(state.items[i]),
      ),
    );
  }
}

class _CartTile extends StatelessWidget {
  const _CartTile({required this.item, required this.maxQty});

  final CartItem item;
  final int maxQty;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<CartCubit>();
    final messenger = ScaffoldMessenger.of(context);

    return Dismissible(
      key: ValueKey(item.lineId),
      direction: DismissDirection.endToStart,
      background: Container(
        color: theme.colorScheme.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(
          Icons.delete_outline,
          color: theme.colorScheme.onErrorContainer,
        ),
      ),
      onDismissed: (_) {
        cubit.remove(item.lineId);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('"${item.title}" ${tr(context, 'retiré du panier')}')),
          );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 72,
              height: 72,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: ProductImage(url: item.imageUrl),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  if (item.size != null) Text('${tr(context, 'Taille :')} ${item.size}'),
                  const SizedBox(height: 4),
                  Text(formatPrice(item.price)),
                  const SizedBox(height: 2),
                  Text(
                    formatPrice(item.lineTotal),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: tr(context, 'Supprimer cet article'),
                  visualDensity: VisualDensity.compact,
                  color: theme.colorScheme.error,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => cubit.remove(item.lineId),
                ),
                IconButton(
                  tooltip: tr(context, 'Diminuer'),
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: item.qty > 1
                      ? () => cubit.decrement(item.lineId)
                      : null,
                ),
                Text('${item.qty}', style: theme.textTheme.titleMedium),
                IconButton(
                  tooltip: tr(context, 'Augmenter'),
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: item.qty < maxQty
                      ? () => cubit.increment(item.lineId)
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalBar extends StatelessWidget {
  const _TotalBar({required this.state});

  final CartState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      elevation: 8,
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${tr(context, 'Total')} (${state.itemCount} ${tr(context, 'article(s)')})'),
                    Text(
                      formatPrice(state.subtotal),
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: () => context.pushApp(const CheckoutPage()),
                child: Text(tr(context, 'Commander')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
