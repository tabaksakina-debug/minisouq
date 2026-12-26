import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minisouq/features/auth/auth_cubit.dart';
import 'package:minisouq/features/auth/auth_repository.dart';

/// Faux dépôt : pas de Firebase dans les tests.
class FakeAuthRepository implements AuthRepository {
  bool fail = false;

  @override
  Future<AppUser?> currentUser() async => null;

  @override
  Future<AppUser> signIn(String email, String password) async {
    if (fail) throw FirebaseAuthException(code: 'invalid-credential');
    return const AppUser(
      uid: 'u1',
      email: 'a@b.com',
      name: 'Sakina',
      role: 'customer',
    );
  }

  @override
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async =>
      AppUser(uid: 'u2', email: email, name: name, role: 'customer');

  @override
  Future<AppUser> signInWithGoogle() async {
    if (fail) throw FirebaseAuthException(code: fail2Code);
    return const AppUser(
      uid: 'g1',
      email: 'g@gmail.com',
      name: 'Sakina G',
      role: 'customer',
      photoUrl: 'https://example.com/p.jpg',
    );
  }

  /// Code d'erreur renvoyé par signInWithGoogle quand fail == true.
  String fail2Code = 'web-context-canceled';

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Future<void> signOut() async {}
}

Future<List<AuthState>> _collect(
  AuthCubit cubit,
  Future<void> Function() action,
) async {
  final states = <AuthState>[];
  final sub = cubit.stream.listen(states.add);
  await action();
  await Future<void>.delayed(Duration.zero);
  await sub.cancel();
  return states;
}

void main() {
  test('UT-07 connexion réussie : loading puis authenticated', () async {
    final cubit = AuthCubit(FakeAuthRepository());
    final states = await _collect(cubit, () => cubit.signIn('a@b.com', '123456'));
    expect(states.map((s) => s.status),
        [AuthStatus.loading, AuthStatus.authenticated]);
    expect(states.last.user?.role, 'customer');
  });

  test('UT-07 mauvais mot de passe : message d\'erreur', () async {
    final repo = FakeAuthRepository()..fail = true;
    final cubit = AuthCubit(repo);
    final states = await _collect(cubit, () => cubit.signIn('a@b.com', 'bad'));
    expect(states.last.status, AuthStatus.error);
    expect(states.last.message, 'Email ou mot de passe incorrect');
  });

  test('inscription : le nouveau compte est "customer"', () async {
    final cubit = AuthCubit(FakeAuthRepository());
    final states = await _collect(
      cubit,
      () => cubit.register(name: 'Sakina', email: 'a@b.com', password: '123456'),
    );
    expect(states.last.status, AuthStatus.authenticated);
    expect(states.last.user?.isAdmin, false);
  });

  test('déconnexion : unauthenticated', () async {
    final cubit = AuthCubit(FakeAuthRepository());
    final states = await _collect(cubit, cubit.signOut);
    expect(states.last.status, AuthStatus.unauthenticated);
  });

  test('Google : succès -> authenticated avec la photo du compte', () async {
    final cubit = AuthCubit(FakeAuthRepository());
    final states = await _collect(cubit, cubit.signInWithGoogle);
    expect(states.map((s) => s.status),
        [AuthStatus.loading, AuthStatus.authenticated]);
    expect(states.last.user?.photoUrl, 'https://example.com/p.jpg');
    expect(states.last.user?.role, 'customer');
  });

  test('Google : page fermée par la personne -> pas de message d\'erreur',
      () async {
    final repo = FakeAuthRepository()..fail = true; // code web-context-canceled
    final cubit = AuthCubit(repo);
    final states = await _collect(cubit, cubit.signInWithGoogle);
    expect(states.last.status, AuthStatus.unauthenticated);
    expect(states.last.message, isNull);
  });

  test('Google : vraie erreur -> message avec le code', () async {
    final repo = FakeAuthRepository()
      ..fail = true
      ..fail2Code = 'internal-error';
    final cubit = AuthCubit(repo);
    final states = await _collect(cubit, cubit.signInWithGoogle);
    expect(states.last.status, AuthStatus.error);
    expect(states.last.message, contains('internal-error'));
  });
}
