import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'auth_repository.dart';

enum AuthStatus { unknown, loading, authenticated, unauthenticated, error }

class AuthState extends Equatable {
  const AuthState(this.status, {this.user, this.message});
  final AuthStatus status;
  final AppUser? user;
  final String? message;

  @override
  List<Object?> get props => [status, user?.uid, user?.role, message];
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repo) : super(const AuthState(AuthStatus.unknown));

  final AuthRepository _repo;

  Future<void> checkSession() async {
    try {
      final user = await _repo.currentUser();
      emit(user == null
          ? const AuthState(AuthStatus.unauthenticated)
          : AuthState(AuthStatus.authenticated, user: user));
    } catch (_) {
      emit(const AuthState(AuthStatus.unauthenticated));
    }
  }

  Future<void> signIn(String email, String password) async {
    emit(const AuthState(AuthStatus.loading));
    try {
      final user = await _repo.signIn(email, password);
      emit(AuthState(AuthStatus.authenticated, user: user));
    } catch (e) {
      emit(AuthState(AuthStatus.error, message: _message(e)));
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    emit(const AuthState(AuthStatus.loading));
    try {
      final user = await _repo.register(
        name: name,
        email: email,
        password: password,
      );
      emit(AuthState(AuthStatus.authenticated, user: user));
    } catch (e) {
      emit(AuthState(AuthStatus.error, message: _message(e)));
    }
  }

  /// Codes renvoyés quand la personne ferme la page Google : pas une erreur.
  static const _cancelCodes = {
    'web-context-canceled',
    'canceled',
    'cancelled-popup-request',
    'popup-closed-by-user',
  };

  Future<void> signInWithGoogle() async {
    emit(const AuthState(AuthStatus.loading));
    try {
      final user = await _repo.signInWithGoogle();
      emit(AuthState(AuthStatus.authenticated, user: user));
    } on FirebaseAuthException catch (e) {
      if (_cancelCodes.contains(e.code)) {
        emit(const AuthState(AuthStatus.unauthenticated));
      } else {
        emit(AuthState(AuthStatus.error, message: _message(e)));
      }
    } catch (e) {
      emit(AuthState(AuthStatus.error, message: _message(e)));
    }
  }

  Future<void> resetPassword(String email) async {
    emit(const AuthState(AuthStatus.loading));
    try {
      await _repo.resetPassword(email);
      emit(const AuthState(
        AuthStatus.unauthenticated,
        message: 'Email de réinitialisation envoyé',
      ));
    } catch (e) {
      emit(AuthState(AuthStatus.error, message: _message(e)));
    }
  }

  Future<void> signOut() async {
    await _repo.signOut();
    emit(const AuthState(AuthStatus.unauthenticated));
  }

  String _message(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-credential':
        case 'user-not-found':
        case 'wrong-password':
          return 'Email ou mot de passe incorrect';
        case 'email-already-in-use':
          return 'Cet email est déjà utilisé';
        case 'weak-password':
          return 'Mot de passe trop faible';
        case 'invalid-email':
          return 'Email invalide';
        case 'network-request-failed':
          return 'Pas de connexion Internet';
        case 'too-many-requests':
          return 'Trop de tentatives, réessayez plus tard';
        case 'account-exists-with-different-credential':
          return 'Un compte existe déjà avec cet email : connectez-vous avec votre mot de passe';
        case 'operation-not-allowed':
          return 'Connexion Google non activée dans la console Firebase';
      }
      return 'Une erreur est survenue (${e.code}). Réessayez.';
    }
    if (e is FirebaseException && e.code == 'permission-denied') {
      return 'Accès refusé par les règles Firestore';
    }
    return 'Une erreur est survenue. Réessayez.';
  }
}
