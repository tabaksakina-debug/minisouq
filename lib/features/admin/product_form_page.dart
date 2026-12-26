import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/app_localizations.dart';
import '../catalog/catalog_repository.dart';
import '../catalog/product.dart';
import 'admin_cubit.dart';

/// Formulaire d'ajout / de modification d'un produit.
/// [product] == null  -> création ; sinon -> modification.
class ProductFormPage extends StatefulWidget {
  const ProductFormPage({super.key, this.product});

  final Product? product;

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  static const _maxImages = 4;

  // Une photo prise/choisie est réduite puis stockée dans le document
  // Firestore (limite 1 Mo par document) : on garde donc un budget total.
  static const _maxImagesChars = 700000;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  late final TextEditingController _sizes;
  final _urlController = TextEditingController();

  late List<String> _images;
  late bool _isActive;
  String? _categoryId;
  bool _saving = false;

  late final Future<List<Category>> _categories;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _title = TextEditingController(text: p?.title ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _price = TextEditingController(text: p == null ? '' : _priceText(p.price));
    _stock = TextEditingController(text: p == null ? '' : '${p.stock}');
    _sizes = TextEditingController(text: p?.availableSizes.join(', ') ?? '');
    _images = [...?p?.imageUrls];
    _isActive = p?.isActive ?? true;
    _categoryId = p?.categoryId;
    _categories = CatalogRepository().categories();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _price.dispose();
    _stock.dispose();
    _sizes.dispose();
    _urlController.dispose();
    super.dispose();
  }

  /// 450000 centimes -> "4500" ; 450050 -> "4500.50"
  static String _priceText(int centimes) {
    if (centimes % 100 == 0) return '${centimes ~/ 100}';
    return (centimes / 100).toStringAsFixed(2);
  }

  /// "4500,50" -> 450050 centimes (null si invalide)
  static int? _parsePrice(String text) {
    final v = double.tryParse(text.trim().replaceAll(',', '.'));
    if (v == null || v <= 0) return null;
    return (v * 100).round();
  }

  int get _imagesChars => _images.fold(0, (s, e) => s + e.length);

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _productImage(String url) {
    if (url.startsWith('data:image/')) {
      try {
        return Image.memory(
          base64Decode(url.substring(url.indexOf(',') + 1)),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
        );
      } catch (_) {
        return const Center(child: Icon(Icons.broken_image));
      }
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
    );
  }

  Future<void> _pick(ImageSource source) async {
    if (_images.length >= _maxImages) {
      _snack('Maximum $_maxImages images par produit.');
      return;
    }
    try {
      // image_picker réduit et compresse la photo pour nous.
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 55,
      );
      if (file == null) return; // l'utilisateur a annulé
      final bytes = await file.readAsBytes();
      final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      if (_imagesChars + dataUri.length > _maxImagesChars) {
        _snack('Images trop lourdes : retirez-en une ou utilisez une adresse web.');
        return;
      }
      if (!mounted) return;
      setState(() => _images.add(dataUri));
    } catch (_) {
      _snack('Impossible d\'accéder à la photo (caméra ou galerie).');
    }
  }

  void _addUrl() {
    final url = _urlController.text.trim();
    if (!(url.startsWith('http://') || url.startsWith('https://'))) {
      _snack('L\'adresse doit commencer par http:// ou https://');
      return;
    }
    if (_images.length >= _maxImages) {
      _snack('Maximum $_maxImages images par produit.');
      return;
    }
    setState(() {
      _images.add(url);
      _urlController.clear();
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) {
      _snack('Choisissez une catégorie.');
      return;
    }
    setState(() => _saving = true);
    final error = await context.read<AdminCubit>().saveProduct(
          id: widget.product?.id,
          title: _title.text.trim(),
          description: _description.text.trim(),
          price: _parsePrice(_price.text)!,
          categoryId: _categoryId!,
          imageUrls: _images,
          stock: int.parse(_stock.text.trim()),
          isActive: _isActive,
          availableSizes: _categoryId == 'vetements'
              ? _sizes.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList()
              : const [],
        );
    if (!mounted) return;
    if (error != null) {
      setState(() => _saving = false);
      _snack(error);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text(_isEdit ? 'Produit modifié' : 'Produit ajouté')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, _isEdit ? 'Modifier le produit' : 'Nouveau produit')),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: tr(context, 'Titre'),
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                final t = (v ?? '').trim();
                if (t.length < 2) return 'Titre obligatoire (2 caractères min.)';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: tr(context, 'Description'),
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: tr(context, 'Prix (DZD)'),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => _parsePrice(v ?? '') == null
                        ? 'Prix invalide'
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _stock,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Stock'),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null || n < 0) return 'Stock invalide';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder<List<Category>>(
              future: _categories,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator();
                }
                final cats = snap.data ?? const <Category>[];
                // Si la catégorie du produit n'existe plus : on ne la présélectionne pas.
                final value =
                    cats.any((c) => c.id == _categoryId) ? _categoryId : null;
                return DropdownButtonFormField<String>(
                  initialValue: value,
                  decoration: InputDecoration(
                    labelText: tr(context, 'Catégorie'),
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final c in cats)
                      DropdownMenuItem(
                        value: c.id,
                        child: Text(Localizations.localeOf(context).languageCode == 'ar' && c.nameAr.isNotEmpty
                            ? c.nameAr
                            : tr(context, c.name)),
                      ),
                  ],
                  onChanged: (v) => setState(() => _categoryId = v),
                  validator: (v) => v == null ? 'Catégorie obligatoire' : null,
                );
              },
            ),
            const SizedBox(height: 8),
            if (_categoryId == 'vetements') ...[
              TextFormField(
                controller: _sizes,
                decoration: InputDecoration(
                  labelText: tr(context, 'Tailles disponibles (ex. S, M, L, XL)'),
                  helperText: tr(context, 'Séparez les tailles par des virgules.'),
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Indiquez au moins une taille.'
                    : null,
              ),
              const SizedBox(height: 12),
            ],
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr(context, 'Produit visible dans la boutique')),
              subtitle: Text(tr(context, 'Désactivé = caché aux clients')),
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
            ),
            const Divider(height: 32),
            Text('${tr(context, 'Photos')} (${_images.length}/$_maxImages)',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (_images.isNotEmpty)
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _images.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) => Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 96,
                          height: 96,
                          child: _productImage(_images[i]),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: InkWell(
                          onTap: () => setState(() => _images.removeAt(i)),
                          child: const CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.black54,
                            child: Icon(Icons.close,
                                size: 16, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(tr(context, 'Caméra')),
                ),
                OutlinedButton.icon(
                  onPressed: () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(tr(context, 'Galerie')),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _urlController,
                    keyboardType: TextInputType.url,
                    decoration: InputDecoration(
                      labelText: tr(context, 'ou adresse web d\'une image'),
                      hintText: 'https://...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: tr(context, 'Ajouter l\'adresse'),
                  onPressed: _addUrl,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(tr(context, _isEdit ? 'Enregistrer' : 'Ajouter le produit')),
            ),
          ],
        ),
      ),
    );
  }
}
