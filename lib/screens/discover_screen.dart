import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../models/recipe.dart';
import 'add_edit_screen.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});
  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final search = TextEditingController();
  Future<List<Meal>>? results;
  bool random = false;
  String query = '';
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void load(String text, {bool surprise = false}) {
    FocusScope.of(context).unfocus();
    if (!surprise && text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escreve o nome de um prato.')),
      );
      return;
    }
    query = text.trim();
    random = surprise;
    setState(() {
      results = ApiService.fetch(query, random: random);
    });
  }

  Future<void> review(Meal meal) async {
    // The API does not provide a reliable cooking time or a local meal category.
    final draft = Recipe(
      name: meal.name,
      category: '',
      cookingTime: 0,
      ingredients: meal.ingredients,
      instructions: meal.instructions,
    );
    final saved = await Navigator.push<Recipe>(
      context,
      MaterialPageRoute(builder: (_) => AddEditScreen(recipe: draft)),
    );
    if (mounted && saved != null) Navigator.pop(context, saved);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Descobrir receitas')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: search,
            textInputAction: TextInputAction.search,
            onSubmitted: (text) => load(text),
            decoration: InputDecoration(
              labelText: 'Pesquisar em inglês',
              hintText: 'Ex. chicken, pasta, cake',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: 'Pesquisar',
                icon: const Icon(Icons.search),
                onPressed: () => load(search.text),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: () => load('', surprise: true),
            icon: const Icon(Icons.shuffle),
            label: const Text('Surpreende-me'),
          ),
          const SizedBox(height: 12),
          const Text(
            'Receitas e imagens de TheMealDB. Toca numa receita para a rever antes de guardar.',
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<Meal>>(
            future: results,
            builder: (context, snapshot) {
              if (results == null) return const SizedBox.shrink();
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return TextButton(
                  onPressed: () => load(query, surprise: random),
                  child: const Text(
                    'Não foi possível carregar as receitas. Tentar novamente',
                  ),
                );
              }
              if (snapshot.requireData.isEmpty) {
                return const Text(
                  'Sem resultados. Experimenta outro nome em inglês.',
                );
              }
              return Column(
                children: [
                  for (final meal in snapshot.requireData)
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox.square(
                            dimension: 52,
                            child: meal.photo.startsWith('https://')
                                ? Image.network(
                                    meal.photo,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, error, stack) =>
                                        const Icon(Icons.restaurant),
                                  )
                                : const Icon(Icons.restaurant),
                          ),
                        ),
                        title: Text(meal.name),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => review(meal),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}
