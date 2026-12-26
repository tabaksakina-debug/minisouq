import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/app_theme.dart';
import '../../core/app_localizations.dart';
import '../../core/format.dart';
import '../../shared/app_routes.dart';
import '../../shared/photo_background.dart';
import '../../shared/product_image.dart';
import 'catalog_cubit.dart';
import 'product.dart';
import 'product_details_page.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({
    super.key,
    this.favoriteIds,
    this.filterFavoritesOnly = false,
    this.onToggleFavorite,
  });

  final Set<String>? favoriteIds;
  final bool filterFavoritesOnly;
  final ValueChanged<String>? onToggleFavorite;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final _search = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String text) {
    _debounce?.cancel();
    setState(() {}); // met à jour la croix "effacer"
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) context.read<CatalogCubit>().search(text);
    });
  }

  String _sortLabel(BuildContext context, ProductSort s) {
    switch (s) {
      case ProductSort.newest:
        return tr(context, 'Plus récents');
      case ProductSort.priceAsc:
        return tr(context, 'Prix croissant');
      case ProductSort.priceDesc:
        return tr(context, 'Prix décroissant');
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CatalogCubit, CatalogState>(
      builder: (context, state) {
        final cubit = context.read<CatalogCubit>();
        final cs = Theme.of(context).colorScheme;
        final showHero = !widget.filterFavoritesOnly &&
            state.categoryId == null && _search.text.isEmpty;
        final products = widget.filterFavoritesOnly
            ? state.products
                .where((p) => widget.favoriteIds?.contains(p.id) ?? false)
                .toList()
            : state.products;

        return RefreshIndicator(
          onRefresh: cubit.refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // ---- Recherche ------------------------------------------------
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                  child: TextField(
                    controller: _search,
                    onChanged: _onSearchChanged,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: tr(context, 'Rechercher un produit'),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _search.clear();
                                cubit.search('');
                                setState(() {});
                              },
                            ),
                    ),
                  ),
                ),
              ),

              // ---- Carrousel de photos --------------------------------------
              if (showHero)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                    child: _HeroCarousel(
                      onSelectCategory: cubit.selectCategory,
                    ),
                  ),
                ),

              // ---- Catégories (pastilles) -------------------------------------
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _CategoryChip(
                        label: tr(context, 'Tout'),
                        selected: state.categoryId == null,
                        onTap: () => cubit.selectCategory(null),
                      ),
                      for (final c in state.categories)
                        _CategoryChip(
                          label: _categoryLabel(context, c.name, c.nameAr),
                          selected: state.categoryId == c.id,
                          onTap: () => cubit.selectCategory(c.id),
                        ),
                    ],
                  ),
                ),
              ),

              // ---- Compteur + tri ---------------------------------------------
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      Text(
                        '${state.products.length} ${tr(context, 'produit(s)')}',
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                      const Spacer(),
                      PopupMenuButton<ProductSort>(
                        tooltip: tr(context, 'Trier'),
                        initialValue: state.sort,
                        onSelected: cubit.setSort,
                        itemBuilder: (_) => [
                          for (final s in ProductSort.values)
                            PopupMenuItem(
                                value: s, child: Text(_sortLabel(context, s))),
                        ],
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.tune, size: 18, color: cs.primary),
                              const SizedBox(width: 6),
                              Text(
                                _sortLabel(context, state.sort),
                                style: TextStyle(
                                  color: cs.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              ..._content(context, state, cubit, products),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _content(
    BuildContext context,
    CatalogState state,
    CatalogCubit cubit,
    List<Product> products,
  ) {
    if (products.isEmpty) {
      Widget child;
      if (state.status == CatalogStatus.loading) {
        child = const CircularProgressIndicator(strokeWidth: 2);
      } else if (state.status == CatalogStatus.error) {
        child = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(state.message ?? tr(context, 'Erreur'), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: cubit.refresh,
              child: Text(tr(context, 'Réessayer')),
            ),
          ],
        );
      } else if (widget.filterFavoritesOnly) {
        child = Text(tr(context, 'Aucun favori pour le moment.'));
      } else {
        child = Text(
          tr(context, 'Aucun produit trouvé.\n(Admin : utilisez le bouton « nuage » en haut pour ajouter des produits de démonstration.)'),
          textAlign: TextAlign.center,
        );
      }
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(padding: const EdgeInsets.all(24), child: child),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240,
            childAspectRatio: 0.6,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
          ),
          itemCount: products.length,
          itemBuilder: (_, i) => _ProductCard(
            product: products[i],
            isFavorite: widget.favoriteIds?.contains(products[i].id) ?? false,
            onToggleFavorite: widget.onToggleFavorite == null
                ? null : () => widget.onToggleFavorite!(products[i].id),
          ),
        ),
      ),
      if (state.hasMore)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: Center(
              child: state.status == CatalogStatus.loading
                  ? const CircularProgressIndicator(strokeWidth: 2)
                  : OutlinedButton(
                      onPressed: cubit.loadMore,
                      child: Text(tr(context, 'Voir plus')),
                    ),
            ),
          ),
        ),
    ];
  }
}

String _categoryLabel(BuildContext context, String french, String arabic) {
  if (Localizations.localeOf(context).languageCode == 'ar' && arabic.isNotEmpty) {
    return arabic;
  }
  return tr(context, french);
}

// ------------------------------------------------------------------- Widgets

/// Une diapositive du carrousel d'accueil.
class _HeroSlide {
  const _HeroSlide({
    required this.image,
    required this.kicker,
    required this.title,
    required this.categoryId,
  });

  final String image; // photo dans assets/images/
  final String kicker;
  final String title;
  final String categoryId; // catégorie ouverte par le bouton
}

const _heroSlides = <_HeroSlide>[
  _HeroSlide(
    image: 'assets/images/hero1.jpg',
    kicker: 'TECH · GAMING',
    title: 'Équipez votre\nquotidien.',
    categoryId: 'gaming',
  ),
  _HeroSlide(
    image: 'assets/images/hero2.jpg',
    kicker: 'MAISON',
    title: 'Une maison\nqui vous ressemble.',
    categoryId: 'maison',
  ),
  _HeroSlide(
    image: 'assets/images/hero3.jpg',
    kicker: 'CUISINE',
    title: 'Le plaisir de cuisiner\nau quotidien.',
    categoryId: 'cuisine',
  ),
];

/// Carrousel d'accueil : photos plein cadre (balayage + défilement
/// automatique). Sans photo, fond teal.
class _HeroCarousel extends StatefulWidget {
  const _HeroCarousel({required this.onSelectCategory});

  final void Function(String categoryId) onSelectCategory;

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  final _controller = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_controller.hasClients) return;
      _controller.animateToPage(
        (_page + 1) % _heroSlides.length,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 190,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: _heroSlides.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) => _HeroSlideView(
                slide: _heroSlides[i],
                onTap: () => widget.onSelectCategory(_heroSlides[i].categoryId),
              ),
            ),
            Positioned(
              right: 18,
              bottom: 18,
              child: Row(
                children: [
                  for (var i = 0; i < _heroSlides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.only(left: 5),
                      width: i == _page ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: AppTheme.onBrand
                            .withValues(alpha: i == _page ? 1 : 0.5),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroSlideView extends StatelessWidget {
  const _HeroSlideView({required this.slide, required this.onTap});

  final _HeroSlide slide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const onBrand = AppTheme.onBrand;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Fond teal : visible seulement si la photo est absente.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF14625C), AppTheme.brand],
            ),
          ),
        ),
        PhotoBackground(asset: slide.image),
        Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(context, slide.kicker),
                style: const TextStyle(
                  color: Color(0xFFE2C187),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                tr(context, slide.title),
                style: const TextStyle(
                  fontFamily: AppTheme.serif,
                  color: onBrand,
                  fontSize: 23,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              Material(
                color: onBrand,
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: onTap,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Découvrir',
                          style: TextStyle(
                            color: AppTheme.brand,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        SizedBox(width: 6),
                        Icon(Icons.arrow_forward,
                            size: 16, color: AppTheme.brand),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Pastille de catégorie : pleine (teal) quand elle est choisie.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? cs.primary : cs.surface,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? cs.primary : cs.outline),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? cs.onPrimary : cs.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, this.isFavorite = false, this.onToggleFavorite});

  final Product product;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final p = product;

    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.pushApp(ProductDetailsPage(product: p)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'product-${p.id}',
                    child: ProductImage(url: p.firstImage),
                  ),
                  if (onToggleFavorite != null)
                    Positioned(
                      top: 8, right: 8,
                      child: IconButton.filledTonal(
                        tooltip: tr(context, isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris'),
                        onPressed: onToggleFavorite,
                        style: IconButton.styleFrom(
                          foregroundColor: isFavorite ? Colors.red : null,
                          backgroundColor: isFavorite
                              ? Colors.red.withValues(alpha: 0.12)
                              : null,
                        ),
                        icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
                      ),
                    ),
                  if (!p.inStock)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: cs.primary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          tr(context, 'RUPTURE'),
                          style: TextStyle(
                            color: cs.onPrimary,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatPrice(p.price),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: p.inStock ? cs.primary : cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Une ligne toujours présente : les cartes gardent la même taille.
                  Row(
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: 15,
                        color: p.ratingCount > 0
                            ? AppTheme.accent
                            : cs.outline,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          p.ratingCount > 0
                              ? '${p.ratingAvg.toStringAsFixed(1)} (${p.ratingCount})'
                              : 'Pas encore d\'avis',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
