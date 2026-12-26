import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/app_theme.dart';
import '../../core/app_localizations.dart';
import '../../core/validators.dart';
import '../../shared/brand.dart';
import '../../shared/photo_background.dart';
import 'auth_cubit.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isRegister = false;
  bool _hide = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final cubit = context.read<AuthCubit>();
    if (_isRegister) {
      cubit.register(
        name: _name.text,
        email: _email.text,
        password: _password.text,
      );
    } else {
      cubit.signIn(_email.text, _password.text);
    }
  }

  void _forgotPassword() {
    final err = Validators.email(_email.text);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'Saisissez votre email d\'abord'))),
      );
      return;
    }
    context.read<AuthCubit>().resetPassword(_email.text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state.message != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(tr(context, state.message!))));
        }
      },
      builder: (context, state) {
        final loading = state.status == AuthStatus.loading;
        return Scaffold(
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ---- Bandeau de marque : photo + voile sombre ----------------
                // Photo : assets/images/auth_bg.jpg. Sans photo, fond teal.
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: const BoxDecoration(
                    color: AppTheme.brand,
                    borderRadius:
                        BorderRadius.vertical(bottom: Radius.circular(32)),
                  ),
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: PhotoBackground(
                          asset: 'assets/images/auth_bg.jpg',
                          overlay: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x66000000), Color(0xB3000000)],
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          MediaQuery.of(context).padding.top + 56,
                          24,
                          48,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: Column(
                            children: [
                              const Wordmark(size: 30, color: AppTheme.onBrand),
                              const SizedBox(height: 14),
                              Container(
                                  width: 36, height: 2, color: AppTheme.accent),
                              const SizedBox(height: 14),
                              Text(
                                'L\'essentiel, livré chez vous.',
                                style: TextStyle(
                                  color:
                                      AppTheme.onBrand.withValues(alpha: 0.85),
                                  fontSize: 14,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ---- Formulaire --------------------------------------------
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              tr(context, _isRegister ? 'Créer un compte' : 'Connexion'),
                              style: theme.textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _isRegister
                                  ? tr(context, 'Quelques secondes pour commencer.')
                                  : tr(context, 'Heureux de vous revoir.'),
                              style: TextStyle(color: cs.onSurfaceVariant),
                            ),
                            const SizedBox(height: 24),
                            if (_isRegister) ...[
                              TextFormField(
                                controller: _name,
                                textCapitalization: TextCapitalization.words,
                                decoration:
                                    InputDecoration(labelText: tr(context, 'Nom')),
                                validator: Validators.name,
                              ),
                              const SizedBox(height: 14),
                            ],
                            TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              decoration:
                                  InputDecoration(labelText: tr(context, 'Email')),
                              validator: Validators.email,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _password,
                              obscureText: _hide,
                              decoration: InputDecoration(
                                labelText: tr(context, 'Mot de passe'),
                                suffixIcon: IconButton(
                                  icon: Icon(_hide
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined),
                                  onPressed: () =>
                                      setState(() => _hide = !_hide),
                                ),
                              ),
                              validator: Validators.password,
                            ),
                            const SizedBox(height: 24),
                            FilledButton(
                              onPressed: loading ? null : _submit,
                              child: loading
                                  ? SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: cs.onPrimary,
                                      ),
                                    )
                                  : Text(_isRegister
                                      ? tr(context, 'S\'INSCRIRE')
                                      : tr(context, 'SE CONNECTER')),
                            ),
                            const SizedBox(height: 18),

                            // ---- Connexion Google ----------------------------
                            Row(
                              children: [
                                const Expanded(child: Divider()),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                  child: Text(
                                    tr(context, 'ou'),
                                    style:
                                        TextStyle(color: cs.onSurfaceVariant),
                                  ),
                                ),
                                const Expanded(child: Divider()),
                              ],
                            ),
                            const SizedBox(height: 18),
                            OutlinedButton.icon(
                              onPressed: loading
                                  ? null
                                  : () => context
                                      .read<AuthCubit>()
                                      .signInWithGoogle(),
                              icon: const Icon(Icons.g_mobiledata, size: 30),
                              label: Text(tr(context, 'Continuer avec Google')),
                            ),
                            const SizedBox(height: 8),
                            if (!_isRegister)
                              TextButton(
                                onPressed: loading ? null : _forgotPassword,
                                child: Text(tr(context, 'Mot de passe oublié ?')),
                              ),
                            TextButton(
                              onPressed: loading
                                  ? null
                                  : () => setState(
                                      () => _isRegister = !_isRegister),
                              child: Text(
                                _isRegister
                                    ? tr(context, 'J\'ai déjà un compte')
                                    : tr(context, 'Créer un compte'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
