import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Logo texte "MINISOUQ" (serif, espacé). [admin] ajoute la mention ADMIN.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 18, this.color, this.admin = false});

  final double size;
  final Color? color;
  final bool admin;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.onSurface;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'MINISOUQ',
          style: TextStyle(
            fontFamily: AppTheme.serif,
            fontSize: size,
            fontWeight: FontWeight.w700,
            letterSpacing: size * 0.22,
            color: c,
          ),
        ),
        if (admin) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              border: Border.all(color: AppTheme.accent),
              borderRadius: BorderRadius.circular(3),
            ),
            child: const Text(
              'ADMIN',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
                color: AppTheme.accent,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
