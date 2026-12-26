import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/app_language_cubit.dart';
import '../../core/app_localizations.dart';
import '../auth/auth_cubit.dart';
import 'theme_cubit.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().state.user;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final mode = context.watch<ThemeCubit>().state;
    final language = context.watch<AppLanguageCubit>().state;
    final displayName = user?.name.trim() ?? '';
    final emailName = user?.email.trim().split('@').first ?? '';
    final initialSource = displayName.isNotEmpty ? displayName : emailName;
    final initial = initialSource.isNotEmpty
        ? initialSource.characters.first.toUpperCase()
        : 'U';

    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Mon profil'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: _Avatar(photoUrl: user?.photoUrl, initial: initial)),
          const SizedBox(height: 14),
          Center(
            child: Text(
              displayName.isNotEmpty ? displayName : emailName,
              style: theme.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 2),
          Center(
            child: Text(
              user?.email ?? '',
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Chip(
              avatar: Icon(
                user?.isAdmin ?? false
                    ? Icons.admin_panel_settings_outlined
                    : Icons.person_outline,
                size: 18,
                color: cs.primary,
              ),
              label: Text(tr(context, user?.isAdmin ?? false ? 'Administrateur' : 'Client')),
            ),
          ),
          const Divider(height: 36),
          Text(tr(context, 'Apparence'), style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: ThemeMode.system,
                icon: Icon(Icons.brightness_auto_outlined),
                label: Text(tr(context, 'Auto')),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                icon: Icon(Icons.light_mode_outlined),
                label: Text(tr(context, 'Clair')),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                icon: Icon(Icons.dark_mode_outlined),
                label: Text(tr(context, 'Sombre')),
              ),
            ],
            selected: {mode},
            onSelectionChanged: (s) =>
                context.read<ThemeCubit>().setMode(s.first),
          ),
          const Divider(height: 36),
          Text(tr(context, 'Langue'), style: theme.textTheme.titleMedium),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: language.languageCode,
            decoration: InputDecoration(
              labelText: tr(context, 'Langue'),
              border: const OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'fr', child: Text('Français')),
              DropdownMenuItem(value: 'ar', child: Text('العربية')),
              DropdownMenuItem(value: 'en', child: Text('English')),
            ],
            onChanged: (value) {
              if (value != null) context.read<AppLanguageCubit>().setLanguage(value);
            },
          ),
          const Divider(height: 36),
          OutlinedButton.icon(
            onPressed: () {
              // On revient à l'accueil puis on se déconnecte :
              // AuthGate affichera la page de connexion.
              Navigator.of(context).popUntil((r) => r.isFirst);
              context.read<AuthCubit>().signOut();
            },
            icon: const Icon(Icons.logout),
            label: Text(tr(context, 'Se déconnecter')),
          ),
        ],
      ),
    );
  }
}

/// Avatar du profil : photo du compte Google si elle existe, sinon l'initiale.
/// Les couleurs viennent du thème (fond + texte assortis), donc la lettre
/// reste lisible en mode clair comme en mode sombre.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.photoUrl, required this.initial});

  final String? photoUrl;
  final String initial;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final letter = Center(
      child: Text(
        initial,
        style: TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.w600,
          color: cs.onPrimaryContainer,
        ),
      ),
    );
    final url = photoUrl;
    return Container(
      width: 96,
      height: 96,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cs.primaryContainer,
        border: Border.all(color: cs.outlineVariant, width: 2),
      ),
      child: (url == null || url.isEmpty)
          ? letter
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => letter,
            ),
    );
  }
}
