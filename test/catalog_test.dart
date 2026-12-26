import 'package:flutter_test/flutter_test.dart';
import 'package:minisouq/core/format.dart';
import 'package:minisouq/features/catalog/catalog_cubit.dart';
import 'package:minisouq/features/catalog/product.dart';

Product _p(String id, int price, {DateTime? createdAt}) => Product(
      id: id,
      title: 'Produit $id',
      description: '',
      price: price,
      categoryId: 'c',
      imageUrls: const [],
      stock: 5,
      isActive: true,
      ratingAvg: 0,
      ratingCount: 0,
      createdAt: createdAt,
    );

void main() {
  group('formatPrice', () {
    test('formate les centimes avec séparateur de milliers', () {
      expect(formatPrice(450000), '4 500,00 DZD');
      expect(formatPrice(1234567), '12 345,67 DZD');
    });

    test('gère zéro et les petites valeurs', () {
      expect(formatPrice(0), '0,00 DZD');
      expect(formatPrice(5), '0,05 DZD');
    });
  });

  group('sortProducts', () {
    final a = _p('a', 300, createdAt: DateTime(2026, 1, 1));
    final b = _p('b', 100, createdAt: DateTime(2026, 3, 1));
    final c = _p('c', 200);

    test('prix croissant', () {
      final ids = sortProducts([a, b, c], ProductSort.priceAsc)
          .map((p) => p.id)
          .toList();
      expect(ids, ['b', 'c', 'a']);
    });

    test('prix décroissant', () {
      final ids = sortProducts([a, b, c], ProductSort.priceDesc)
          .map((p) => p.id)
          .toList();
      expect(ids, ['a', 'c', 'b']);
    });

    test('plus récents d\'abord, sans date à la fin', () {
      final ids = sortProducts([a, b, c], ProductSort.newest)
          .map((p) => p.id)
          .toList();
      expect(ids, ['b', 'a', 'c']);
    });

    test('ne modifie pas la liste d\'origine', () {
      final original = [a, b, c];
      sortProducts(original, ProductSort.priceAsc);
      expect(original.map((p) => p.id).toList(), ['a', 'b', 'c']);
    });
  });
}
