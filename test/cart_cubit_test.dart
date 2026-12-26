import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minisouq/features/cart/cart_cubit.dart';
import 'package:minisouq/features/cart/cart_item.dart';
import 'package:minisouq/features/cart/cart_repository.dart';
import 'package:minisouq/features/catalog/product.dart';

/// Faux dépôt en mémoire : pas de Firebase ni de Hive dans les tests.
class FakeCartRepository implements CartRepository {
  List<CartItem> saved = [];

  @override
  Future<List<CartItem>> load() async => saved;

  @override
  Future<void> save(List<CartItem> items) async => saved = items;
}

Product _product({String id = 'a', int price = 4500, int stock = 10}) =>
    Product(
      id: id,
      title: 'Produit $id',
      description: '',
      price: price,
      categoryId: 'c',
      imageUrls: const [],
      stock: stock,
      isActive: true,
      ratingAvg: 0,
      ratingCount: 0,
    );

void main() {
  group('CartCubit', () {
    test('UT-01 : le sous-total vaut 10200 (2 x 4500 + 1 x 1200)', () async {
      final repo = FakeCartRepository()
        ..saved = const [
          CartItem(productId: 'a', title: 'A', price: 4500, qty: 2, stock: 10),
          CartItem(productId: 'b', title: 'B', price: 1200, qty: 1, stock: 10),
        ];
      final cubit = CartCubit(repo);
      await cubit.load();
      expect(cubit.state.subtotal, 10200);
      expect(cubit.state.itemCount, 3);
    });

    test('UT-02 : ajouter 2 fois le même produit donne 1 ligne, qty 2',
        () async {
      final cubit = CartCubit(FakeCartRepository());
      await cubit.addItem(_product());
      await cubit.addItem(_product());
      expect(cubit.state.items.length, 1);
      expect(cubit.state.items.first.qty, 2);
    });

    test('UT-03 : la quantité ne dépasse jamais le stock', () async {
      final cubit = CartCubit(FakeCartRepository());
      final p = _product(stock: 3);
      for (var i = 0; i < 3; i++) {
        expect(await cubit.addItem(p), CartResult.added);
      }
      expect(await cubit.addItem(p), CartResult.limitReached);
      expect(cubit.state.items.first.qty, 3);
    });

    test('UT-03 : la quantité ne dépasse jamais 10 même avec un gros stock',
        () async {
      final cubit = CartCubit(FakeCartRepository());
      final p = _product(stock: 50);
      for (var i = 0; i < 12; i++) {
        await cubit.addItem(p);
      }
      expect(cubit.state.items.first.qty, 10);
    });

    test('un produit en rupture n\'est pas ajouté', () async {
      final cubit = CartCubit(FakeCartRepository());
      expect(await cubit.addItem(_product(stock: 0)), CartResult.outOfStock);
      expect(cubit.state.isEmpty, true);
    });

    test('setQty borne la quantité entre 1 et min(10, stock)', () async {
      final cubit = CartCubit(FakeCartRepository());
      await cubit.addItem(_product(stock: 5));
      await cubit.setQty('a', 99);
      expect(cubit.state.items.first.qty, 5);
      await cubit.setQty('a', 0);
      expect(cubit.state.items.first.qty, 1);
    });

    test('remove et clear vident le panier', () async {
      final cubit = CartCubit(FakeCartRepository());
      await cubit.addItem(_product(id: 'a'));
      await cubit.addItem(_product(id: 'b'));
      await cubit.remove('a');
      expect(cubit.state.items.map((e) => e.productId).toList(), ['b']);
      await cubit.clear();
      expect(cubit.state.isEmpty, true);
    });

    test('le panier est sauvegardé dans le dépôt', () async {
      final repo = FakeCartRepository();
      final cubit = CartCubit(repo);
      await cubit.addItem(_product());
      expect(repo.saved.length, 1);
    });

    blocTest<CartCubit, CartState>(
      'ajouter un nouveau produit émet un état avec 1 ligne',
      build: () => CartCubit(FakeCartRepository()),
      act: (c) => c.addItem(_product()),
      expect: () => [
        isA<CartState>().having((s) => s.items.length, 'items', 1),
      ],
    );
  });
}
