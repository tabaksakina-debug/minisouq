import 'dart:math';

import 'package:equatable/equatable.dart';

import '../catalog/product.dart';

class CartItem extends Equatable {
  const CartItem({
    required this.productId,
    required this.title,
    this.imageUrl,
    this.size,
    required this.price,
    required this.qty,
    required this.stock,
  });

  final String productId;
  final String title;
  final String? imageUrl;
  final String? size;

  /// Prix unitaire en centimes (copie du prix au moment de l'ajout).
  final int price;
  final int qty;

  /// Stock connu au moment de l'ajout (sert à limiter la quantité).
  final int stock;

  /// La quantité maximale suit le stock connu du produit.
  int get maxQty => max(1, stock);

  int get lineTotal => price * qty;
  String get lineId => '$productId::${size ?? ''}';

  factory CartItem.fromProduct(Product p, {String? size}) => CartItem(
        productId: p.id,
        title: p.title,
        imageUrl: p.firstImage,
        size: size,
        price: p.price,
        qty: 1,
        stock: p.stock,
      );

  CartItem copyWith({int? qty, int? stock}) => CartItem(
        productId: productId,
        title: title,
        imageUrl: imageUrl,
        size: size,
        price: price,
        qty: qty ?? this.qty,
        stock: stock ?? this.stock,
      );

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'title': title,
        'imageUrl': imageUrl,
        'size': size,
        'price': price,
        'qty': qty,
        'stock': stock,
      };

  factory CartItem.fromMap(Map<String, dynamic> m) => CartItem(
        productId: (m['productId'] ?? '') as String,
        title: (m['title'] ?? '') as String,
        imageUrl: m['imageUrl'] as String?,
        size: m['size'] as String?,
        price: (m['price'] as num?)?.toInt() ?? 0,
        qty: (m['qty'] as num?)?.toInt() ?? 1,
        stock: (m['stock'] as num?)?.toInt() ?? 0,
      );

  @override
  List<Object?> get props => [productId, title, imageUrl, size, price, qty, stock];
}
