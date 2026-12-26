import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    this.photoUrl,
  });
  final String uid;
  final String email;
  final String name;
  final String role; // 'customer' ou 'admin'

  /// Photo du compte Google (null pour un compte email / mot de passe).
  final String? photoUrl;

  bool get isAdmin => role == 'admin';
}

class AuthRepository {
  AuthRepository({FirebaseAuth? auth, FirebaseFirestore? db})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Future<AppUser?> currentUser() async {
    final u = _auth.currentUser;
    if (u == null) return null;
    return _loadProfile(u);
  }

  Future<AppUser> signIn(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _loadProfile(cred.user!);
  }

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final u = cred.user!;
    await u.updateDisplayName(name.trim());
    await _db.collection('users').doc(u.uid).set({
      'displayName': name.trim(),
      'email': email.trim(),
      'role': 'customer',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return AppUser(
      uid: u.uid,
      email: email.trim(),
      name: name.trim(),
      role: 'customer',
    );
  }

  /// Authentification Google native. La fiche Firestore est créée au premier
  /// passage avec le rôle client (voir _loadProfile).
  Future<AppUser> signInWithGoogle() async {
    final account = await GoogleSignIn().signIn();
    if (account == null) {
      throw FirebaseAuthException(code: 'canceled', message: 'Connexion annulée');
    }
    final tokens = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: tokens.accessToken,
      idToken: tokens.idToken,
    );
    final cred = await _auth.signInWithCredential(credential);
    return _loadProfile(cred.user!);
  }

  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() async {
    await GoogleSignIn().signOut();
    await _auth.signOut();
  }

  Future<AppUser> _loadProfile(User u) async {
    final ref = _db.collection('users').doc(u.uid);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        'displayName': u.displayName ?? '',
        'email': u.email ?? '',
        'role': 'customer',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return AppUser(
        uid: u.uid,
        email: u.email ?? '',
        name: u.displayName ?? '',
        role: 'customer',
        photoUrl: u.photoURL,
      );
    }
    final d = snap.data()!;
    return AppUser(
      uid: u.uid,
      email: u.email ?? '',
      name: (d['displayName'] ?? '') as String,
      role: (d['role'] ?? 'customer') as String,
      photoUrl: u.photoURL,
    );
  }
}
