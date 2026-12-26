import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog_repository.dart';
import 'product.dart';

enum CatalogStatus { loading, ready, error }

enum ProductSort { newest, priceAsc, priceDesc }

/// Trie une liste de produits (fonction pure, facile à tester).
List<Product> sortProducts(List<Product> products, ProductSort sort) {
  final list = [...products];
  switch (sort) {
    case ProductSort.priceAsc:
      list.sort((a, b) => a.price.compareTo(b.price));
    case ProductSort.priceDesc:
      list.sort((a, b) => b.price.compareTo(a.price));
    case ProductSort.newest:
      list.sort((a, b) {
        final da = a.createdAt;
        final db = b.createdAt;
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return db.compareTo(da);
      });
  }
  return list;
}

class CatalogState extends Equatable {
  const CatalogState({
    this.status = CatalogStatus.loading,
    this.categories = const [],
    this.products = const [],
    this.categoryId,
    this.query = '',
    this.sort = ProductSort.newest,
    this.limit = CatalogCubit.pageSize,
    this.hasMore = false,
    this.message,
  });

  final CatalogStatus status;
  final List<Category> categories;
  final List<Product> products;
  final String? categoryId;
  final String query;
  final ProductSort sort;
  final int limit;
  final bool hasMore;
  final String? message;

  CatalogState copyWith({
    CatalogStatus? status,
    List<Category>? categories,
    List<Product>? products,
    String? categoryId,
    bool clearCategory = false,
    String? query,
    ProductSort? sort,
    int? limit,
    bool? hasMore,
    String? message,
  }) {
    return CatalogState(
      status: status ?? this.status,
      categories: categories ?? this.categories,
      products: products ?? this.products,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      query: query ?? this.query,
      sort: sort ?? this.sort,
      limit: limit ?? this.limit,
      hasMore: hasMore ?? this.hasMore,
      message: message,
    );
  }

  @override
  List<Object?> get props => [
        status,
        categories,
        products,
        categoryId,
        query,
        sort,
        limit,
        hasMore,
        message,
      ];
}

class CatalogCubit extends Cubit<CatalogState> {
  CatalogCubit(this._repo) : super(const CatalogState());

  static const pageSize = 20;

  static const _sortKey = 'catalogSort';

  final CatalogRepository _repo;
  int _request = 0;
  bool _sortRestored = false;

  Future<void> ensureHoodieProduct() async {
    await _repo.ensureHoodieProduct();
    await load();
  }

  /// Relit le tri choisi la dernière fois (une seule fois par Cubit).
  Future<void> _restoreSort() async {
    if (_sortRestored) return;
    _sortRestored = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final name = prefs.getString(_sortKey);
      final sort = ProductSort.values.firstWhere(
        (s) => s.name == name,
        orElse: () => state.sort,
      );
      if (!isClosed && sort != state.sort) emit(state.copyWith(sort: sort));
    } catch (_) {
      // Sans stockage disponible, on garde le tri par défaut.
    }
  }

  Future<void> _saveSort(ProductSort sort) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_sortKey, sort.name);
    } catch (_) {}
  }

  Future<void> load() async {
    await _restoreSort();
    try {
      final cats = await _repo.categories();
      if (isClosed) return;
      emit(state.copyWith(categories: cats));
    } catch (_) {
      // Les catégories ne sont pas bloquantes : on continue avec les produits.
    }
    await _fetch();
  }

  Future<void> refresh() {
    emit(state.copyWith(limit: pageSize));
    return load();
  }

  Future<void> selectCategory(String? id) {
    if (id == state.categoryId) return Future.value();
    emit(state.copyWith(
      categoryId: id,
      clearCategory: id == null,
      limit: pageSize,
    ));
    return _fetch();
  }

  Future<void> search(String text) {
    final q = text.trim();
    if (q == state.query) return Future.value();
    emit(state.copyWith(query: q, limit: pageSize));
    return _fetch();
  }

  void setSort(ProductSort sort) {
    emit(state.copyWith(
      sort: sort,
      products: sortProducts(state.products, sort),
    ));
    _saveSort(sort);
  }

  Future<void> loadMore() {
    if (!state.hasMore || state.status == CatalogStatus.loading) {
      return Future.value();
    }
    emit(state.copyWith(limit: state.limit + pageSize));
    return _fetch();
  }

  /// Retourne un message d'erreur, ou null si tout s'est bien passé.
  Future<String?> seedDemo() async {
    try {
      await _repo.seedDemoData();
      await load();
      return null;
    } catch (_) {
      return 'Impossible d\'ajouter les produits de démo (règles Firestore ?).';
    }
  }

  Future<void> _fetch() async {
    final id = ++_request;
    emit(state.copyWith(status: CatalogStatus.loading));
    try {
      final page = await _repo.products(
        categoryId: state.categoryId,
        query: state.query,
        limit: state.limit,
      );
      if (id != _request || isClosed) return;
      emit(state.copyWith(
        status: CatalogStatus.ready,
        products: sortProducts(page.products, state.sort),
        hasMore: page.hasMore,
      ));
    } catch (_) {
      if (id != _request || isClosed) return;
      emit(state.copyWith(
        status: CatalogStatus.error,
        message: 'Impossible de charger les produits. Vérifiez votre connexion.',
      ));
    }
  }
}
