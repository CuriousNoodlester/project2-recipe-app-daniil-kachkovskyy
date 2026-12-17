import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';

class AccountScreen extends StatefulWidget {
  final bool link;
  const AccountScreen({super.key, required this.link});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool register = false;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void notify(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> submit({bool reset = false}) async {
    final auth = context.read<AuthProvider>();
    final address = email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(address)) {
      notify('Introduz um email válido.');
      return;
    }
    if (reset) {
      final ok = await auth.run(() => auth.service.reset(address));
      if (mounted && ok) {
        notify('Se existir uma conta, receberás um email de recuperação.');
      }
      return;
    }
    if (password.text.length < 6) {
      notify('Usa pelo menos 6 caracteres.');
      return;
    }
    await auth.run(
      () => auth.service.email(
        address,
        password.text,
        register: register || widget.link,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final label = widget.link
        ? 'Associar conta'
        : register
        ? 'Criar conta'
        : 'Entrar';
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.restaurant_menu,
                    size: 52,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  Text(
                    'Plated',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    widget.link
                        ? 'Mantém as tuas receitas. Associa a sessão atual a um email novo ou a uma conta GitHub ainda não associada.'
                        : register
                        ? 'Cria a tua conta'
                        : 'Entra para ver as tuas receitas.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: password,
                    obscureText: true,
                    onSubmitted: (_) => submit(),
                    decoration: const InputDecoration(
                      labelText: 'Palavra-passe',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (auth.error != null)
                    Text(
                      auth.error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  const SizedBox(height: 16),
                  if (auth.busy) const LinearProgressIndicator(),
                  FilledButton(
                    onPressed: auth.busy ? null : () => submit(),
                    child: Text(label),
                  ),
                  OutlinedButton.icon(
                    onPressed: auth.busy
                        ? null
                        : () => auth.run(auth.service.github),
                    icon: const Icon(Icons.code),
                    label: Text(
                      widget.link ? 'Associar GitHub' : 'Entrar com GitHub',
                    ),
                  ),
                  if (!widget.link) ...[
                    TextButton(
                      onPressed: auth.busy
                          ? null
                          : () => setState(() => register = !register),
                      child: Text(register ? 'Já tenho conta' : 'Criar conta'),
                    ),
                    if (!register)
                      TextButton(
                        onPressed: auth.busy ? null : () => submit(reset: true),
                        child: const Text('Recuperar palavra-passe'),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final settings = context.watch<SettingsProvider>();
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ListTile(
            leading: const Icon(Icons.person),
            title: Text(user?.email ?? user?.displayName ?? 'Conta'),
            subtitle: Text(
              user?.providerData
                      .map(
                        (p) => p.providerId == 'password'
                            ? 'Email e palavra-passe'
                            : p.providerId,
                      )
                      .join(', ') ??
                  '',
            ),
          ),
          const Divider(),
          if (settings.failed)
            const Text(
              'Não foi possível sincronizar o tema. Verifica as regras do Firestore.',
            ),
          DropdownButton<ThemeMode>(
            value: settings.mode,
            isExpanded: true,
            items: const [
              DropdownMenuItem(
                value: ThemeMode.system,
                child: Text('Tema do sistema'),
              ),
              DropdownMenuItem(
                value: ThemeMode.light,
                child: Text('Tema claro'),
              ),
              DropdownMenuItem(
                value: ThemeMode.dark,
                child: Text('Tema escuro'),
              ),
            ],
            onChanged: (v) {
              if (v != null) settings.setTheme(v);
            },
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: auth.busy
                ? null
                : () async {
                    final ok = await auth.run(auth.service.logout);
                    if (ok && context.mounted) Navigator.pop(context);
                  },
            child: const Text('Terminar sessão'),
          ),
          if (auth.error != null) Text(auth.error!),
        ],
      ),
    );
  }
}
