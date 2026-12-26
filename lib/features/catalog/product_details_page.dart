import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/format.dart';
import '../../core/app_localizations.dart';
import '../../shared/app_routes.dart';
import '../../shared/product_image.dart';
import '../auth/auth_cubit.dart';
import '../cart/cart_cubit.dart';
import '../cart/cart_page.dart';
import '../orders/orders_cubit.dart';
import '../reviews/reviews_section.dart';
import 'product.dart';

class ProductDetailsPage extends StatefulWidget {
  const ProductDetailsPage({super.key, required this.product});

  final Product product;

  @override
  State<ProductDetailsPage> createState() => _ProductDetailsPageState();
}

class _ProductDetailsPageState extends State<ProductDetailsPage> {
  String? _selectedSize;

  Future<void> _addToCart(BuildContext context) async {
    final cart = context.read<CartCubit>();
    final orders = context.read<OrdersCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final result = await cart.addItem(widget.product, size: _selectedSize);
    if (!context.mounted) return;

    final text = switch (result) {
      CartResult.added => tr(context, 'Ajouté au panier'),
      CartResult.limitReached => tr(context, 'Stock maximal atteint pour ce produit'),
      CartResult.outOfStock => tr(context, 'Produit en rupture de stock'),
    };
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          action: result == CartResult.added
              ? SnackBarAction(
                  label: tr(context, 'VOIR'),
                  onPressed: () => navigator
                      .push(appRoute(cart, orders, const CartPage())),
                )
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final p = widget.product;
    final isAdmin = context.watch<AuthCubit>().state.user?.isAdmin ?? false;
    final canBuy = p.inStock && !isAdmin;

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        children: [
          _Gallery(productId: p.id, images: p.imageUrls),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.title, style: theme.textTheme.headlineSmall),
                if (p.availableSizes.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(tr(context, 'Choisir une taille'), style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, children: [
                    for (final size in p.availableSizes)
                      ChoiceChip(label: Text(size), selected: _selectedSize == size,
                        onSelected: (_) => setState(() => _selectedSize = size)),
                  ]),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      formatPrice(p.price),
                      style: theme.textTheme.titleLarge,
                    ),
                    const Spacer(),
                    Icon(
                      p.inStock ? Icons.check_circle_outline : Icons.block,
                      size: 16,
                      color: p.inStock ? cs.tertiary : cs.error,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      p.inStock ? '${tr(context, 'En stock')} (${p.stock})' : tr(context, 'Rupture de stock'),
                      style: TextStyle(
                        color: p.inStock ? cs.tertiary : cs.error,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 32),
                Text(
                  tr(context, 'DESCRIPTION').toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  p.description.isEmpty
                      ? tr(context, 'Aucune description.')
                      : p.description,
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                ),
                const Divider(height: 40),
                ReviewsSection(productId: p.id),
              ],
            ),
          ),
        ],
      ),
      // Barre d'achat toujours visible en bas de l'écran.
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            border: Border(top: BorderSide(color: cs.outlineVariant)),
          ),
          child: FilledButton.icon(
            onPressed: canBuy && (p.availableSizes.isEmpty || _selectedSize != null)
                ? () => _addToCart(context) : null,
            icon: const Icon(Icons.shopping_bag_outlined),
            label: Text(
              isAdmin
                  ? tr(context, 'PANIER RÉSERVÉ AUX CLIENTS')
                  : p.inStock
                      ? '${tr(context, 'AJOUTER AU PANIER')} · ${formatPrice(p.price)}'
                      : tr(context, 'INDISPONIBLE'),
            ),
          ),
        ),
      ),
    );
  }
}

/// Galerie de photos (balayage horizontal) avec points indicateurs.
class _Gallery extends StatefulWidget {
  const _Gallery({required this.productId, required this.images});

  final String productId;
  final List<String> images;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final List<String?> images =
        widget.images.isEmpty ? <String?>[null] : widget.images;

    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: images.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) {
              final img = ProductImage(url: images[i]);
              // Le Hero (animation depuis la liste) ne concerne que la 1re photo.
              return i == 0
                  ? Hero(tag: 'product-${widget.productId}', child: img)
                  : img;
            },
          ),
          if (images.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < images.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _index ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == _index
                            ? cs.primary
                            : cs.primary.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
