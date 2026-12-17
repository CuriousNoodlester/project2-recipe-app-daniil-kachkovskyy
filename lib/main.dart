import 'providers/data_provider.dart';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'services/firestore_service.dart';
import 'screens/account_screen.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(
              'Falha ao iniciar o Firebase. Verifica a configuração.',
            ),
          ),
        ),
      ),
    );
    return;
  }
  runApp(
    MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => AuthProvider())],
      child: const Plated(),
    ),
  );
}

class Plated extends StatelessWidget {
  const Plated({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>().service;
    return StreamBuilder<User?>(
      stream: auth.users,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const AppShell(
            home: Scaffold(
              body: Center(child: Text('Erro ao carregar a sessão.')),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const AppShell(
            home: Scaffold(body: Center(child: CircularProgressIndicator())),
          );
        }
        final user = snapshot.data;
        if (user == null || user.isAnonymous) {
          return AppShell(home: AccountScreen(link: user != null));
        }
        return Provider<FirestoreService>(
          key: ValueKey(user.uid),
          create: (_) => FirestoreService(user.uid),
          child: ChangeNotifierProvider(
            create: (context) => DataProvider(context.read<FirestoreService>()),
            child: ChangeNotifierProvider(
              create: (_) => SettingsProvider(user.uid),
              child: const AppShell(home: HomeScreen()),
            ),
          ),
        );
      },
    );
  }
}

class AppShell extends StatelessWidget {
  final Widget home;
  const AppShell({super.key, required this.home});
  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFFE76F51);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Plated',
      themeMode: context.watch<SettingsProvider?>()?.mode ?? ThemeMode.system,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        scaffoldBackgroundColor: const Color(0xFFFAF8F5),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
      ),
      home: home,
    );
  }
}
