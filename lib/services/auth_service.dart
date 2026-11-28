import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  AuthService({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _auth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> _syncUserProfile(User? user, {required bool isNewUser}) async {
    if (user == null) return;
    final userRef = _firestore.collection('users').doc(user.uid);
    final payload = <String, dynamic>{
      'uid': user.uid,
      'email': user.email ?? '',
      'lastLoginAt': FieldValue.serverTimestamp(),
    };
    if (isNewUser) {
      payload['createdAt'] = FieldValue.serverTimestamp();
    }
    await userRef.set(payload, SetOptions(merge: true));
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _syncUserProfile(credential.user, isNewUser: false);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapErrorCode(e.code));
    } catch (_) {
      throw const AuthException('Unable to sign in. Please try again.');
    }
  }

  Future<void> register({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _syncUserProfile(credential.user, isNewUser: true);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapErrorCode(e.code));
    } catch (_) {
      throw const AuthException('Unable to create account. Please try again.');
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  String _mapErrorCode(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return 'Authentication error ($code). Please try again.';
    }
  }
}