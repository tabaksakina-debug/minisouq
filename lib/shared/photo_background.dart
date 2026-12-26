import 'package:flutter/material.dart';

/// Photo de fond (dossier assets/images/) avec un voile sombre pour que le
/// texte posé dessus reste lisible. Si la photo n'existe pas, rien n'est
/// affiché : le fond de couleur placé derrière reste visible.
class PhotoBackground extends StatelessWidget {
  const PhotoBackground({
    super.key,
    required this.asset,
    this.overlay = const LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [Color(0xB3000000), Color(0x33000000)],
    ),
  });

  final String asset;
  final Gradient overlay;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: 1200, // limite la mémoire utilisée par les grandes photos
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      frameBuilder: (context, child, frame, wasSync) => Stack(
        fit: StackFit.expand,
        children: [
          child,
          DecoratedBox(decoration: BoxDecoration(gradient: overlay)),
        ],
      ),
    );
  }
}
