import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_theme.dart';
import 'core/app_language_cubit.dart';
import 'core/app_localizations.dart';
import 'features/auth/auth_cubit.dart';
import 'features/auth/auth_page.dart';
import 'features/auth/auth_repository.dart';
import 'features/cart/cart_repository.dart';
import 'features/connectivity/connectivity_cubit.dart';
import 'features/home/home_page.dart';
import 'features/profile/theme_cubit.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Stockage local du panier (fonctionne hors ligne).
  await Hive.initFlutter();
  await Hive.openBox<String>(CartRepositoryImpl.boxName);
  final prefs = await SharedPreferences.getInstance();
  runApp(MiniSouqApp(prefs: prefs));
}

class MiniSouqApp extends StatelessWidget {
  const MiniSouqApp({super.key, required this.prefs});

  final SharedPreferences prefs;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AuthCubit(AuthRepository())..checkSession()),
        BlocProvider(create: (_) => ThemeCubit(prefs)),
        BlocProvider(create: (_) => AppLanguageCubit(prefs)),
        BlocProvider(create: (_) => ConnectivityCubit()),
      ],
      child: BlocBuilder<AppLanguageCubit, Locale>(
        builder: (context, locale) => BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, mode) => MaterialApp(
          title: 'MiniSouq',
          debugShowCheckedModeBanner: false,
          locale: locale,
          supportedLocales: AppLanguageCubit.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          // Bandeau "hors ligne" affiché en bas de TOUS les écrans.
          builder: (context, child) => BlocBuilder<ConnectivityCubit, bool>(
            builder: (context, online) => Column(
              children: [
                Expanded(
                  child: MediaQuery.removePadding(
                    context: context,
                    removeBottom: !online,
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
                if (!online)
                  Material(
                    color: AppTheme.danger,
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.wifi_off, size: 16, color: Colors.white),
                            SizedBox(width: 8),
                            Text(
                              tr(context, 'Hors ligne : certaines actions sont indisponibles'),
                              style: TextStyle(color: Colors.white, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          home: const AuthGate(),
        ),
      ),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        if (state.status == AuthStatus.authenticated && state.user != null) {
          return HomePage(user: state.user!);
        }
        if (state.status == AuthStatus.unknown) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return const AuthPage();
      },
    );
  }
}
