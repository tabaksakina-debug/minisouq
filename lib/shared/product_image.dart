import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Affiche l'image d'un produit. Trois formats d'adresse sont acceptés :
/// - "asset:products/p_001.jpg" -> photo fournie dans l'appli (assets/images/)
/// - "https://..."              -> image sur internet
/// - "data:image/jpeg;base64,..." -> photo prise par l'admin (caméra/galerie)
class ProductImage extends StatefulWidget {
  const ProductImage({super.key, this.url, this.fit = BoxFit.cover});

  final String? url;
  final BoxFit fit;

  @override
  State<ProductImage> createState() => _ProductImageState();
}

class _ProductImageState extends State<ProductImage> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  @override
  void didUpdateWidget(covariant ProductImage old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) _decode();
  }

  void _decode() {
    final u = widget.url;
    if (u != null && u.startsWith('data:')) {
      try {
        _bytes = base64Decode(u.substring(u.indexOf(',') + 1));
      } catch (_) {
        _bytes = null;
      }
    } else {
      _bytes = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Pas de photo (ou photo introuvable) : fond neutre discret.
    final placeholder = Container(
      color: cs.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(Icons.photo_outlined, size: 32, color: cs.outline),
    );

    final u = widget.url;
    if (u == null || u.isEmpty) return placeholder;

    if (u.startsWith('asset:')) {
      return Image.asset(
        'assets/images/${u.substring(6)}',
        fit: widget.fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    if (u.startsWith('data:')) {
      if (_bytes == null) return placeholder;
      return Image.memory(
        _bytes!,
        fit: widget.fit,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    return CachedNetworkImage(
      imageUrl: u,
      fit: widget.fit,
      width: double.infinity,
      height: double.infinity,
      placeholder: (_, __) => placeholder,
      errorWidget: (_, __, ___) => placeholder,
    );
  }
}
