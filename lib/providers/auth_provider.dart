import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:flutter/material.dart';

import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final service = AuthService();
  bool busy = false;
  String? error;
  Future<bool> run(Future<void> Function() action) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on FirebaseAuthException catch (e) {
      error = switch (e.code) {
        'invalid-email' => 'Verifica o endereço de email.',
        'weak-password' => 'Escolhe uma palavra-passe mais forte.',
        'email-already-in-use' ||
        'credential-already-in-use' ||
        'account-exists-with-different-credential' => 'Esta conta já existe. Para manter as receitas locais, associa um email novo.',
        'operation-not-allowed' => 'Método de acesso desativado no Firebase.',
        'network-request-failed' => 'Verifica a ligação à internet.',
        'too-many-requests' =>
          'Aguarda alguns minutos antes de tentar novamente.',
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'Email ou palavra-passe incorretos.',
        _ => 'Não foi possível concluir o pedido (${e.code}).',
      };
    } catch (_) {
      error = 'Não foi possível concluir o pedido. Tenta novamente.';
    } finally {
      busy = false;
      notifyListeners();
    }
    return false;
  }
}

class SettingsProvider extends ChangeNotifier {
  final DocumentReference<Map<String, dynamic>> ref;
  late final StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>
  subscription;
  ThemeMode mode = ThemeMode.system;
  bool failed = false;
  bool closed = false;
  SettingsProvider(String uid)
    : ref = FirebaseFirestore.instance.doc('users/$uid/settings/appearance') {
    subscription = ref.snapshots().listen((doc) {
      if (closed) return;
      mode = decode(doc.data()?['theme']);
      failed = false;
      notifyListeners();
    }, onError: (_) => reportError());
  }
  static ThemeMode decode(Object? name) => ThemeMode.values.firstWhere(
    (v) => v.name == name,
    orElse: () => ThemeMode.system,
  );
  void reportError() {
    if (closed) return;
    failed = true;
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode value) async {
    mode = value;
    failed = false;
    notifyListeners();
    try {
      await ref.set({'theme': value.name});
    } catch (_) {
      reportError();
    }
  }

  @override
  void dispose() {
    closed = true;
    subscription.cancel();
    super.dispose();
  }
}
