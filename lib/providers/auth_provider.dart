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
  ThemeMode mode = ThemeMode.system;
  void setTheme(ThemeMode value) {
    mode = value;
    notifyListeners();
  }
}
