import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_localizations.dart';
import '../../shared/app_routes.dart';
import '../../shared/brand.dart';
import '../admin/admin_page.dart';
import '../auth/auth_repository.dart';
import '../cart/cart_cubit.dart';
import '../cart/cart_page.dart';
import '../cart/cart_repository.dart';
import '../catalog/catalog_cubit.dart';
import '../catalog/catalog_page.dart';
import '../catalog/catalog_repository.dart';
import '../orders/order_repository.dart';
import '../orders/orders_cubit.dart';
import '../orders/orders_page.dart';
import '../profile/profile_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => CatalogCubit(CatalogRepository())..load()),
        BlocProvider(
          create: (_) => CartCubit(CartRepositoryImpl(uid: user.uid))..load(),
        ),
        BlocProvider(
          create: (_) => OrdersCubit(OrderRepository(), user.uid)..start(),
        ),
      ],
      // Le stock change quand une commande est passée ou annulée :
      // on recharge le catalogue pour afficher les nouvelles valeurs.
      child: BlocListener<OrdersCubit, OrdersState>(
        listenWhen: (a, b) =>
            a.status == OrdersStatus.ready && a.orders != b.orders,
        listener: (context, _) => context.read<CatalogCubit>().refresh(),
        child: _HomeView(user: user),
      ),
    );
  }
}

class _HomeView extends StatefulWidget {
  const _HomeView({required this.user});
  final AppUser user;

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  int _tab = 0;
  Set<String> _favorites = {};

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) setState(() => _favorites = prefs.getStringList('minisouq_favorites_${widget.user.uid}')?.toSet() ?? {});
    });
    if (widget.user.isAdmin) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          await context.read<CatalogCubit>().ensureHoodieProduct();
        } catch (error) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Échec de l’ajout du hoodie : $error')),
          );
        }
      });
    }
  }

  Future<void> _toggleFavorite(String id) async {
    final next = {..._favorites};
    if (!next.add(id)) next.remove(id);
    setState(() => _favorites = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('minisouq_favorites_${widget.user.uid}', next.toList());
  }

  Future<void> _seed(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<CatalogCubit>().seedDemo();
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(content: Text(error ?? tr(context, 'Produits manquants ajoutés'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final salesPage = user.isAdmin
        ? const AdminSalesPage()
        : CatalogPage(
            favoriteIds: _favorites,
            filterFavoritesOnly: true,
            onToggleFavorite: _toggleFavorite,
          );
    final pages = <Widget>[
      CatalogPage(favoriteIds: _favorites, onToggleFavorite: _toggleFavorite),
      _CategoriesTab(onSelect: (id) {
        context.read<CatalogCubit>().selectCategory(id);
        setState(() => _tab = 0);
      }),
      salesPage,
      user.isAdmin
          ? AdminCustomerOrdersPage(adminUserId: user.uid)
          : const OrdersPage(),
      const ProfilePage(),
    ];
    return Scaffold(
      appBar: _tab < 3 && !(user.isAdmin && _tab == 2) ? AppBar(
        centerTitle: true,
        title: Wordmark(size: 21, admin: user.isAdmin),
        actions: [
          if (user.isAdmin) ...[
            IconButton(
              tooltip: tr(context, 'Espace admin'),
              icon: const Icon(Icons.admin_panel_settings_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => AdminPage(adminUserId: user.uid)),
              ),
            ),
            IconButton(
              tooltip: tr(context, 'Ajouter les produits manquants'),
              icon: const Icon(Icons.cloud_upload_outlined),
              onPressed: () => _seed(context),
            ),
          ] else ...[
            BlocBuilder<CartCubit, CartState>(
              buildWhen: (a, b) => a.itemCount != b.itemCount,
              builder: (context, cart) => IconButton(
                tooltip: tr(context, 'Panier'),
                icon: Badge.count(
                  count: cart.itemCount,
                  isLabelVisible: cart.itemCount > 0,
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
                onPressed: () => context.pushApp(const CartPage()),
              ),
            ),
          ],
        ],
      ) : null,
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: tr(context, 'Accueil')),
          NavigationDestination(icon: const Icon(Icons.grid_view_outlined), selectedIcon: const Icon(Icons.grid_view), label: tr(context, 'Catégories')),
          NavigationDestination(
            icon: Icon(user.isAdmin ? Icons.bar_chart_outlined : Icons.favorite_border),
            selectedIcon: Icon(user.isAdmin ? Icons.bar_chart : Icons.favorite),
            label: tr(context, user.isAdmin ? 'Ventes' : 'Favoris'),
          ),
          NavigationDestination(icon: const Icon(Icons.receipt_long_outlined), selectedIcon: const Icon(Icons.receipt_long), label: tr(context, 'Commandes')),
          NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: tr(context, 'Profil')),
        ],
      ),
    );
  }
}

class _CategoriesTab extends StatelessWidget {
  const _CategoriesTab({required this.onSelect});
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => BlocBuilder<CatalogCubit, CatalogState>(
    builder: (context, state) => ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(tr(context, 'Parcourir les catégories'), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        for (final category in state.categories)
          Card(child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
              child: Icon(_categoryIcon(category.id)),
            ),
            title: Text(Localizations.localeOf(context).languageCode == 'ar' && category.nameAr.isNotEmpty
                ? category.nameAr
                : tr(context, category.name)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => onSelect(category.id),
          )),
      ],
    ),
  );

  IconData _categoryIcon(String id) => switch (id) {
        'gaming' => Icons.sports_esports_outlined,
        'audio' => Icons.headphones_outlined,
        'computing' => Icons.computer_outlined,
        'phones' => Icons.phone_android_outlined,
        'vetements' => Icons.checkroom_outlined,
        'living_room' => Icons.weekend_outlined,
        'chambre' => Icons.bed_outlined,
        'food' => Icons.restaurant_outlined,
        'cuisine' => Icons.kitchen_outlined,
        'maison' => Icons.chair_outlined,
        _ => Icons.category_outlined,
      };
}
