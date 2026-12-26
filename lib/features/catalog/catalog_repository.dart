import 'package:cloud_firestore/cloud_firestore.dart';

import 'product.dart';

class ProductPage {
  const ProductPage(this.products, this.hasMore);
  final List<Product> products;
  final bool hasMore;
}

class CatalogRepository {
  CatalogRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Ajoute le hoodie à la première ouverture admin sans écraser les stocks
  /// existants ni recréer un produit supprimé.
  Future<void> ensureHoodieProduct() async {
    final categoryRef = _db.collection('categories').doc('vetements');
    final productRef = _db.collection('products').doc('p_021');
    final deletedRef =
        _db.collection('categories').doc('_deletedProductMarkers');
    final category = _demoCategories.firstWhere((c) => c['id'] == 'vetements');
    final product = _demoProducts.firstWhere((p) => p['id'] == 'p_021');
    final title = product['title'] as String;

    await _db.runTransaction((tx) async {
      final categorySnap = await tx.get(categoryRef);
      final productSnap = await tx.get(productRef);
      final deletedSnap = await tx.get(deletedRef);

      if (!categorySnap.exists) {
        tx.set(categoryRef, {
          'name': category['name'],
          'nameAr': category['nameAr'],
          'iconUrl': '',
          'order': category['order'],
          'isActive': true,
        });
      }
      final deletedIds = (deletedSnap.data()?['deletedIds'] as List?) ?? const [];
      if (!productSnap.exists && !deletedIds.contains('p_021')) {
        tx.set(productRef, {
          'title': title,
          'titleLower': title.toLowerCase(),
          'description': product['description'],
          'price': product['price'],
          'categoryId': product['categoryId'],
          'imageUrls': const ['asset:products/p_021.jpg'],
          'stock': product['stock'],
          'availableSizes': product['availableSizes'],
          'isActive': true,
          'ratingAvg': product['ratingAvg'],
          'ratingCount': product['ratingCount'],
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<List<Category>> categories() async {
    final snap = await _db.collection('categories').get();
    final list = snap.docs
        .where((d) => d.data()['isActive'] != false)
        .map((d) => Category.fromMap(d.id, d.data()))
        .toList();
    list.sort((a, b) => a.order.compareTo(b.order));
    return list;
  }

  /// Sans recherche : produits actifs (filtrés par catégorie si choisie).
  /// Avec recherche : intervalle sur titleLower (préfixe du titre).
  /// Le filtrage "actif" et "catégorie" de la recherche se fait côté
  /// application pour éviter de créer des index composites.
  Future<ProductPage> products({
    String? categoryId,
    String query = '',
    required int limit,
  }) async {
    Query<Map<String, dynamic>> q = _db.collection('products');
    final text = query.trim().toLowerCase();

    if (text.isNotEmpty) {
      q = q
          .where('titleLower', isGreaterThanOrEqualTo: text)
          .where('titleLower', isLessThanOrEqualTo: '$text');
    } else {
      q = q.where('isActive', isEqualTo: true);
      if (categoryId != null) {
        q = q.where('categoryId', isEqualTo: categoryId);
      }
    }

    final snap = await q.limit(limit).get();
    var list = snap.docs.map((d) => Product.fromMap(d.id, d.data())).toList();
    if (text.isNotEmpty) {
      list = list.where((p) => p.isActive).toList();
      if (categoryId != null) {
        list = list.where((p) => p.categoryId == categoryId).toList();
      }
    }
    return ProductPage(list, snap.docs.length >= limit);
  }

  /// Ajoute des catégories et des produits de démonstration (réservé admin).
  Future<void> seedDemoData() async {
    final categoryRefs = [
      for (final c in _demoCategories)
        _db.collection('categories').doc(c['id'] as String),
    ];
    final productRefs = [
      for (final p in _demoProducts)
        _db.collection('products').doc(p['id'] as String),
    ];
    final deletedMarkersRef =
        _db.collection('categories').doc('_deletedProductMarkers');
    final legacyCategoryRefs = [
      for (final id in const ['electronics', 'fashion', 'home'])
        _db.collection('categories').doc(id),
    ];

    await _db.runTransaction((tx) async {
      final categorySnapshots = [
        for (final ref in categoryRefs) await tx.get(ref),
      ];
      final productSnapshots = [
        for (final ref in productRefs) await tx.get(ref),
      ];
      final deletedMarkersSnap = await tx.get(deletedMarkersRef);
      final deletedIds =
          (deletedMarkersSnap.data()?['deletedIds'] as List?) ?? const [];
      for (final ref in legacyCategoryRefs) {
        await tx.get(ref);
      }

      // Seed uniquement les documents manquants : ne remet pas en stock les
      // produits déjà vendus et ne ressuscite pas ceux supprimés par l'admin.
      for (var i = 0; i < _demoCategories.length; i++) {
        if (categorySnapshots[i].exists) continue;
        final c = _demoCategories[i];
        tx.set(categoryRefs[i], {
          'name': c['name'],
          'nameAr': c['nameAr'],
          'iconUrl': '',
          'order': c['order'],
          'isActive': true,
        });
      }
      for (var i = 0; i < _demoProducts.length; i++) {
        final id = _demoProducts[i]['id'] as String;
        if (productSnapshots[i].exists || deletedIds.contains(id)) continue;
        final p = _demoProducts[i];
        final title = p['title'] as String;
        tx.set(productRefs[i], {
          'title': title,
          'titleLower': title.toLowerCase(),
          'description': p['description'],
          'price': p['price'],
          'categoryId': p['categoryId'],
          'imageUrls': ['asset:products/$id.jpg'],
          'stock': p['stock'],
          if (p.containsKey('availableSizes'))
            'availableSizes': p['availableSizes'],
          'isActive': true,
          'ratingAvg': p['ratingAvg'],
          'ratingCount': p['ratingCount'],
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      for (final ref in legacyCategoryRefs) {
        tx.set(ref, {'isActive': false}, SetOptions(merge: true));
      }
    });
  }
}

const _demoCategories = <Map<String, Object>>[
  {'id': 'vetements', 'name': 'Vêtements', 'nameAr': 'ملابس', 'order': 1},
  {'id': 'living_room', 'name': 'Maison · Living room', 'nameAr': 'غرفة الجلوس', 'order': 2},
  {'id': 'chambre', 'name': 'Maison · Chambre', 'nameAr': 'غرفة النوم', 'order': 3},
  {'id': 'food', 'name': 'Alimentation', 'nameAr': 'غذاء', 'order': 4},
  {'id': 'gaming', 'name': 'Gaming', 'nameAr': 'الألعاب', 'order': 1},
  {'id': 'audio', 'name': 'Audio', 'nameAr': 'الصوتيات', 'order': 2},
  {'id': 'computing', 'name': 'Informatique', 'nameAr': 'معلوماتية', 'order': 3},
  {'id': 'phones', 'name': 'Téléphonie', 'nameAr': 'الهواتف', 'order': 4},
  {'id': 'maison', 'name': 'Maison', 'nameAr': 'المنزل', 'order': 5},
  {'id': 'cuisine', 'name': 'Cuisine', 'nameAr': 'المطبخ', 'order': 6},
];

const _demoProducts = <Map<String, Object>>[
  {
    'id': 'p_001',
    'title': 'Console de jeu 825 Go',
    'description': 'Console de salon nouvelle génération, SSD ultra rapide, 4K.',
    'price': 8500000,
    'categoryId': 'gaming',
    'stock': 3,
    'ratingAvg': 4.8,
    'ratingCount': 21,
  },
  {
    'id': 'p_002',
    'title': 'Manette de jeu sans fil',
    'description': 'Manette ergonomique sans fil, batterie rechargeable.',
    'price': 950000,
    'categoryId': 'gaming',
    'stock': 18,
    'ratingAvg': 4.5,
    'ratingCount': 14,
  },
  {
    'id': 'p_003',
    'title': 'Casque gaming',
    'description': 'Casque avec micro antibruit et son surround 7.1.',
    'price': 1200000,
    'categoryId': 'gaming',
    'stock': 5,
    'ratingAvg': 4.4,
    'ratingCount': 9,
  },
  {
    'id': 'p_004',
    'title': 'Clavier mécanique RGB',
    'description': 'Clavier mécanique rétroéclairé, switches rapides.',
    'price': 850000,
    'categoryId': 'gaming',
    'stock': 12,
    'ratingAvg': 4.3,
    'ratingCount': 11,
  },
  {
    'id': 'p_005',
    'title': 'Écouteurs sans fil',
    'description': 'Écouteurs avec boîtier de charge et réduction de bruit.',
    'price': 620000,
    'categoryId': 'audio',
    'stock': 15,
    'ratingAvg': 4.2,
    'ratingCount': 8,
  },
  {
    'id': 'p_006',
    'title': 'Enceinte Bluetooth',
    'description': 'Enceinte portable étanche, 12 heures d\'autonomie.',
    'price': 450000,
    'categoryId': 'audio',
    'stock': 24,
    'ratingAvg': 4.5,
    'ratingCount': 12,
  },
  {
    'id': 'p_007',
    'title': 'Casque audio sans fil',
    'description': 'Casque circum-aural, autonomie 30 heures.',
    'price': 1500000,
    'categoryId': 'audio',
    'stock': 7,
    'ratingAvg': 4.6,
    'ratingCount': 10,
  },
  {
    'id': 'p_008',
    'title': 'Souris sans fil',
    'description': 'Souris compacte silencieuse, connexion USB ou Bluetooth.',
    'price': 250000,
    'categoryId': 'computing',
    'stock': 40,
    'ratingAvg': 4.1,
    'ratingCount': 16,
  },
  {
    'id': 'p_009',
    'title': 'Ordinateur portable 15"',
    'description': 'Portable 15,6 pouces, 16 Go de mémoire, SSD 512 Go.',
    'price': 9500000,
    'categoryId': 'computing',
    'stock': 4,
    'ratingAvg': 4.7,
    'ratingCount': 7,
  },
  {
    'id': 'p_010',
    'title': 'Disque dur externe 1 To',
    'description': 'Stockage portable USB 3.0, 1 To.',
    'price': 1100000,
    'categoryId': 'computing',
    'stock': 20,
    'ratingAvg': 4.3,
    'ratingCount': 6,
  },
  {
    'id': 'p_011',
    'title': 'Smartphone 128 Go',
    'description': 'Écran OLED 6,5 pouces, triple capteur photo.',
    'price': 3800000,
    'categoryId': 'phones',
    'stock': 9,
    'ratingAvg': 4.4,
    'ratingCount': 18,
  },
  {
    'id': 'p_012',
    'title': 'Chargeur rapide 30W',
    'description': 'Chargeur USB-C rapide, compatible smartphones et tablettes.',
    'price': 180000,
    'categoryId': 'phones',
    'stock': 0,
    'ratingAvg': 4.0,
    'ratingCount': 5,
  },
  {
    'id': 'p_013',
    'title': 'Lampe de bureau LED',
    'description': 'Lampe LED réglable, trois intensités, port USB intégré.',
    'price': 290000,
    'categoryId': 'maison',
    'stock': 18,
    'ratingAvg': 4.6,
    'ratingCount': 12,
  },
  {
    'id': 'p_014',
    'title': 'Plaid doux',
    'description': 'Plaid en polaire ultra doux, 130 x 170 cm.',
    'price': 260000,
    'categoryId': 'maison',
    'stock': 9,
    'ratingAvg': 4.1,
    'ratingCount': 6,
  },
  {
    'id': 'p_015',
    'title': 'Coussin décoratif',
    'description': 'Coussin déhoussable en lin, 45 x 45 cm.',
    'price': 140000,
    'categoryId': 'maison',
    'stock': 25,
    'ratingAvg': 4.2,
    'ratingCount': 7,
  },
  {
    'id': 'p_016',
    'title': 'Set de 6 tasses',
    'description': 'Six tasses en céramique, lavables au lave-vaisselle.',
    'price': 210000,
    'categoryId': 'cuisine',
    'stock': 22,
    'ratingAvg': 4.3,
    'ratingCount': 9,
  },
  {
    'id': 'p_017',
    'title': 'Cafetière électrique',
    'description': 'Cafetière filtre 1,2 L avec arrêt automatique.',
    'price': 750000,
    'categoryId': 'cuisine',
    'stock': 11,
    'ratingAvg': 4.4,
    'ratingCount': 13,
  },
  {
    'id': 'p_018',
    'title': 'Poêle antiadhésive 28 cm',
    'description': 'Poêle antiadhésive, tous feux dont induction.',
    'price': 280000,
    'categoryId': 'cuisine',
    'stock': 16,
    'ratingAvg': 4.2,
    'ratingCount': 8,
  },
  {
    'id': 'p_019',
    'title': 'Bougies parfumées',
    'description': 'Lot de bougies parfumées en cire naturelle, 40 heures de combustion.',
    'price': 180000,
    'categoryId': 'maison',
    'stock': 30,
    'ratingAvg': 4.5,
    'ratingCount': 10,
  },
  {
    'id': 'p_021',
    'title': 'H&M Grey Zip Hoodie for Men',
    'description': 'Sweat zippé à capuche gris clair pour homme, coupe ample H&M.',
    'price': 200000,
    'categoryId': 'vetements',
    'stock': 20,
    'availableSizes': ['S', 'M', 'L', 'XL'],
    'ratingAvg': 0,
    'ratingCount': 0,
  },
];
