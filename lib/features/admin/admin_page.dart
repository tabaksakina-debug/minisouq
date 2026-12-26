import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/format.dart';
import '../../core/app_localizations.dart';
import '../catalog/product.dart';
import '../../shared/product_image.dart';
import '../orders/order.dart';
import 'admin_cubit.dart';
import 'admin_orders_tab.dart';
import 'admin_repository.dart';
import 'product_form_page.dart';

/// Espace administrateur : 3 onglets (Produits, Commandes, Ventes).
class AdminPage extends StatelessWidget {
  const AdminPage({super.key, this.adminUserId});

  final String? adminUserId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AdminCubit(AdminRepository())..start(),
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: Text(tr(context, 'Espace admin')),
            bottom: TabBar(
              tabs: [
                Tab(icon: const Icon(Icons.inventory_2_outlined), text: tr(context, 'Produits')),
                Tab(icon: const Icon(Icons.receipt_long_outlined), text: tr(context, 'Commandes')),
                Tab(icon: const Icon(Icons.bar_chart_outlined), text: tr(context, 'Ventes')),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _ProductsTab(),
              AdminOrdersTab(excludeUserId: adminUserId),
              AdminSalesTab(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom navigation destination for admins: every customer's order, live.
class AdminCustomerOrdersPage extends StatelessWidget {
  const AdminCustomerOrdersPage({super.key, required this.adminUserId});

  final String adminUserId;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => AdminCubit(AdminRepository())..start(),
        child: Scaffold(
          appBar: AppBar(title: Text(tr(context, 'Commandes clients'))),
          body: AdminOrdersTab(excludeUserId: adminUserId),
        ),
      );
}

/// Écran de ventes accessible depuis l'onglet principal réservé aux admins.
class AdminSalesPage extends StatelessWidget {
  const AdminSalesPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => AdminCubit(AdminRepository())..start(),
        child: Scaffold(
          appBar: AppBar(title: Text(tr(context, 'Ventes'))),
          body: const AdminSalesTab(),
        ),
      );
}

// ------------------------------------------------------------------ Produits

class _ProductsTab extends StatelessWidget {
  const _ProductsTab();

  void _openForm(BuildContext context, [Product? product]) {
    final cubit = context.read<AdminCubit>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: ProductFormPage(product: product),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Scaffold interne : permet d'avoir le bouton "+" seulement sur cet onglet.
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: Text(tr(context, 'Produit')),
      ),
      body: BlocBuilder<AdminCubit, AdminState>(
        builder: (context, state) {
          if (!state.productsLoaded) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.products.isEmpty) {
            return Center(
              child: Text(state.error ?? tr(context, 'Aucun produit. Appuyez sur +.')),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 96),
            itemCount: state.products.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final p = state.products[i];
              final muted = !p.isActive;
              return ListTile(
                onTap: () => _openForm(context, p),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: Opacity(
                      opacity: muted ? 0.4 : 1,
                      child: ProductImage(url: p.firstImage),
                    ),
                  ),
                ),
                title: Text(
                  p.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: muted
                      ? TextStyle(color: Theme.of(context).disabledColor)
                      : null,
                ),
                subtitle: Text(
                  '${formatPrice(p.price)} · stock ${p.stock}'
                  '${muted ? ' · désactivé' : ''}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: tr(context, 'Supprimer le produit'),
                      icon: const Icon(Icons.delete_outline, size: 22, color: Colors.white),
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFFB3261E),
                        foregroundColor: Colors.white,
                        shape: const CircleBorder(),
                        minimumSize: const Size(40, 40),
                        maximumSize: const Size(40, 40),
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () => _confirmDelete(context, p),
                    ),
                    Switch(
                      value: p.isActive,
                      onChanged: (v) async {
                        final messenger = ScaffoldMessenger.of(context);
                        final error = await context.read<AdminCubit>().setActive(p.id, v);
                        if (error != null) messenger.showSnackBar(SnackBar(content: Text(error)));
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr(dialogContext, 'Supprimer ce produit ?')),
        content: Text(tr(dialogContext,
            'Cette action supprimera le produit et ses avis. Les anciennes commandes seront conservées.')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Annuler')),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.delete_outline),
            label: Text(tr(dialogContext, 'Supprimer définitivement')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<AdminCubit>().deleteProduct(product.id);
    if (!context.mounted) return;
    messenger.showSnackBar(SnackBar(
      content: Text(error ?? tr(context, 'Produit supprimé')),
    ));
  }
}

// -------------------------------------------------------------------- Ventes

class AdminSalesTab extends StatelessWidget {
  const AdminSalesTab({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AdminCubit, AdminState>(
      builder: (context, state) {
        if (!state.ordersLoaded) {
          return const Center(child: CircularProgressIndicator());
        }
        final s = state.summary;
        final theme = Theme.of(context);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.payments_outlined,
                    label: tr(context, 'Chiffre d\'affaires'),
                    value: formatPrice(s.revenue),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.shopping_bag_outlined,
                    label: tr(context, 'Commandes'),
                    value: '${s.activeCount}',
                    hint: s.cancelledCount > 0
                        ? '+ ${s.cancelledCount} ${tr(context, 'annulée(s)')}'
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _StatCard(
              icon: Icons.shopping_basket_outlined,
              label: tr(context, 'Panier moyen'),
              value: formatPrice(s.averageBasket),
            ),
            const SizedBox(height: 24),
            Text(tr(context, 'Commandes par statut'), style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final st in OrderStatus.values)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(tr(context, st.label)),
                trailing: Text(
                  '${s.byStatus[st] ?? 0}',
                  style: theme.textTheme.titleMedium,
                ),
              ),
            const SizedBox(height: 16),
            Text(tr(context, 'Produits les plus vendus'), style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (s.topProducts.isEmpty)
              Text(tr(context, 'Pas encore de ventes.'))
            else
              for (final t in s.topProducts)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(t.title),
                  trailing: Text('${t.qty} ${tr(context, 'vendu(s)')}'),
                ),
            const SizedBox(height: 8),
            Text(
              tr(context, 'Le chiffre d\'affaires exclut les commandes annulées.'),
              style: theme.textTheme.bodySmall,
            ),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.hint,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text(label, style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            if (hint != null) Text(hint!, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
