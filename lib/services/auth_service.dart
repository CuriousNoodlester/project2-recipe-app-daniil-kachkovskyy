import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final _auth = FirebaseAuth.instance;
  late final Stream<User?> users = _auth.userChanges();

  Future<void> email(
    String email,
    String password, {
    required bool register,
  }) async {
    final current = _auth.currentUser;
    if (current != null && current.isAnonymous) {
      // Link in place so the old Firestore document paths remain valid.
      await current.linkWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );
    } else if (register) {
      await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } else {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    }
  }

  Future<void> github() async {
    final provider = GithubAuthProvider();
    final current = _auth.currentUser;
    if (current != null && current.isAnonymous) {
      await current.linkWithProvider(provider);
    } else {
      await _auth.signInWithProvider(provider);
    }
  }

  Future<void> reset(String email) =>
      _auth.sendPasswordResetEmail(email: email);
  Future<void> logout() => _auth.signOut();
}
