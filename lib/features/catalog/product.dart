import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class Category extends Equatable {
  const Category({
    required this.id,
    required this.name,
    required this.nameAr,
    required this.order,
  });

  final String id;
  final String name;
  final String nameAr;
  final int order;

  factory Category.fromMap(String id, Map<String, dynamic> d) => Category(
        id: id,
        name: (d['name'] ?? '') as String,
        nameAr: (d['nameAr'] ?? '') as String,
        order: (d['order'] as num?)?.toInt() ?? 0,
      );

  @override
  List<Object?> get props => [id, name, nameAr, order];
}

class Product extends Equatable {
  const Product({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.categoryId,
    required this.imageUrls,
    required this.stock,
    required this.isActive,
    required this.ratingAvg,
    required this.ratingCount,
    this.availableSizes = const [],
    this.createdAt,
  });

  final String id;
  final String title;
  final String description;

  /// Prix en centimes (entier) : 450000 = 4 500,00 DZD
  final int price;
  final String categoryId;
  final List<String> imageUrls;
  final int stock;
  final bool isActive;
  final double ratingAvg;
  final int ratingCount;
  /// Tailles disponibles (utilisé pour les vêtements).
  final List<String> availableSizes;
  final DateTime? createdAt;

  String? get firstImage => imageUrls.isEmpty ? null : imageUrls.first;
  bool get inStock => stock > 0;

  factory Product.fromMap(String id, Map<String, dynamic> d) => Product(
        id: id,
        title: (d['title'] ?? '') as String,
        description: (d['description'] ?? '') as String,
        price: (d['price'] as num?)?.toInt() ?? 0,
        categoryId: (d['categoryId'] ?? '') as String,
        imageUrls: ((d['imageUrls'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        stock: (d['stock'] as num?)?.toInt() ?? 0,
        isActive: (d['isActive'] ?? true) as bool,
        ratingAvg: (d['ratingAvg'] as num?)?.toDouble() ?? 0,
        ratingCount: (d['ratingCount'] as num?)?.toInt() ?? 0,
        availableSizes: ((d['availableSizes'] as List?) ?? const [])
            .map((e) => e.toString()).toList(),
        createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      );

  @override
  List<Object?> get props => [id, title, price, categoryId, stock, isActive, availableSizes];
}
