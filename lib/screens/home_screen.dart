import 'pantry_screen.dart';
import 'planner_screen.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../models/recipe.dart';
import '../widgets/recipe_card.dart';
import 'add_edit_screen.dart';
import 'discover_screen.dart';
import 'account_screen.dart';

import 'package:provider/provider.dart';

import '../services/firestore_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final firestoreService = context.read<FirestoreService>();
  late Stream<List<Recipe>> recipeStream = firestoreService.getRecipes();
  final searchController = TextEditingController();

  String searchQuery = '';

  String selectedFilter = 'Todas';

  final List<String> filters = ['Todas', 'Favoritas', ...categories];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  String normalizeText(String text) {
    return text
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[áàãâ]'), 'a')
        .replaceAll(RegExp(r'[éèê]'), 'e')
        .replaceAll(RegExp(r'[íìî]'), 'i')
        .replaceAll(RegExp(r'[óòõô]'), 'o')
        .replaceAll(RegExp(r'[úùûü]'), 'u')
        .replaceAll('ç', 'c');
  }

  List<Recipe> filteredRecipes(List<Recipe> recipes) {
    final query = normalizeText(searchQuery);

    return recipes.where((recipe) {
      final matchesFilter =
          selectedFilter == 'Todas' ||
          (selectedFilter == 'Favoritas' && recipe.isFavorite) ||
          recipe.category == selectedFilter;

      final matchesSearch =
          normalizeText(recipe.name).contains(query) ||
          normalizeText(recipe.ingredients).contains(query);

      return matchesFilter && matchesSearch;
    }).toList();
  }

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> saveChange(Future<void> operation, String success) async {
    final timer = Timer(const Duration(seconds: 6), () {
      message('A aguardar sincronização. Verifica a ligação.');
    });
    try {
      await operation;
      message(success);
    } catch (e) {
      debugPrint('Firestore: $e');
      message(
        'Não foi possível guardar a alteração. Verifica a ligação e as permissões.',
      );
    } finally {
      timer.cancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Plano semanal',
          icon: const Icon(Icons.calendar_month_outlined),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PlannerScreen()),
          ),
        ),
        title: const Text('Plated'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Perfil',
            icon: const Icon(Icons.person_outline),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Descobrir receitas',
            icon: const Icon(Icons.explore_outlined),
            onPressed: () async {
              final recipe = await Navigator.push<Recipe>(
                context,
                MaterialPageRoute(builder: (_) => const DiscoverScreen()),
              );
              if (!mounted || recipe == null) return;
              searchController.clear();
              setState(() {
                selectedFilter = 'Todas';
                searchQuery = '';
              });
              await saveChange(
                firestoreService.addRecipe(recipe),
                'Receita importada com sucesso!',
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<List<Recipe>>(
        stream: recipeStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(
                  () => recipeStream = firestoreService.getRecipes(),
                ),
                child: const Text(
                  'Erro ao carregar as receitas. Tentar novamente',
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final recipes = snapshot.requireData;
          final visibleRecipes = filteredRecipes(recipes);
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'As minhas receitas',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.kitchen_outlined),
                      label: const Text('Despensa'),
                      onPressed: () async {
                        final copy = await Navigator.push<Recipe>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PantryScreen(),
                          ),
                        );
                        if (!mounted || copy == null) return;
                        searchController.clear();
                        setState(() {
                          selectedFilter = 'Todas';
                          searchQuery = '';
                        });
                        await saveChange(
                          firestoreService.addRecipe(copy),
                          'Receita adaptada guardada!',
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: searchController,

                  decoration: InputDecoration(
                    hintText: 'Pesquisar receitas ou ingredientes',
                    prefixIcon: const Icon(Icons.search),

                    suffixIcon: searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              searchController.clear();

                              setState(() {
                                searchQuery = '';
                              });
                            },
                          )
                        : null,

                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),

                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),

                  onChanged: (value) {
                    setState(() {
                      searchQuery = value;
                    });
                  },

                  onTapOutside: (event) {
                    FocusScope.of(context).unfocus();
                  },
                ),

                const SizedBox(height: 12),

                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,

                  child: Row(
                    children: filters.map((filter) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),

                        child: ChoiceChip(
                          label: Text(filter),

                          selected: selectedFilter == filter,

                          showCheckmark: false,

                          avatar: filter == 'Favoritas'
                              ? const Icon(Icons.favorite, size: 18)
                              : null,

                          onSelected: (selected) {
                            setState(() {
                              selectedFilter = filter;
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 16),

                Expanded(
                  child: visibleRecipes.isEmpty
                      ? Align(
                          alignment: Alignment(0, -0.2),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.menu_book_outlined,
                                size: 80,
                                color: Colors.grey,
                              ),

                              SizedBox(height: 16),

                              Text(
                                recipes.isEmpty
                                    ? 'Ainda não tens receitas'
                                    : 'Nenhuma receita encontrada',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              SizedBox(height: 8),

                              Text(
                                recipes.isEmpty
                                    ? 'Carrega no botão + para adicionar uma receita.'
                                    : 'Experimenta outra pesquisa ou seleciona outro filtro.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: visibleRecipes.length,

                          itemBuilder: (context, index) {
                            final recipe = visibleRecipes[index];

                            return Dismissible(
                              key: ValueKey(recipe.id),

                              direction: DismissDirection.endToStart,

                              background: Container(
                                margin: const EdgeInsets.all(4),
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),

                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(12),
                                ),

                                child: const Icon(
                                  Icons.delete,
                                  color: Colors.white,
                                ),
                              ),

                              confirmDismiss: (direction) async {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (context) {
                                    return AlertDialog(
                                      title: const Text('Eliminar receita'),

                                      content: Text(
                                        'Tem a certeza de que pretende eliminar "${recipe.name}"?',
                                      ),

                                      actions: [
                                        TextButton(
                                          onPressed: () {
                                            Navigator.pop(context, false);
                                          },
                                          child: const Text('Cancelar'),
                                        ),

                                        TextButton(
                                          onPressed: () {
                                            Navigator.pop(context, true);
                                          },
                                          child: const Text(
                                            'Eliminar',
                                            style: TextStyle(color: Colors.red),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                );
                                if (confirmed == true && mounted) {
                                  await saveChange(
                                    firestoreService.deleteRecipe(recipe.id),
                                    'Receita eliminada com sucesso!',
                                  );
                                }
                                // The stream removes the card when Firestore reports the deletion.
                                return false;
                              },
                              child: RecipeCard(
                                recipe: recipe,
                                onFavorite: () => saveChange(
                                  firestoreService.toggleFavorite(recipe),
                                  'Favoritos atualizados.',
                                ),
                                onEdit: () async {
                                  final updatedRecipe =
                                      await Navigator.push<Recipe>(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              AddEditScreen(recipe: recipe),
                                        ),
                                      );

                                  if (!mounted) return;

                                  if (updatedRecipe != null) {
                                    await saveChange(
                                      firestoreService.updateRecipe(
                                        updatedRecipe,
                                      ),
                                      'Receita atualizada com sucesso!',
                                    );
                                  }
                                },
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final newRecipe = await Navigator.push<Recipe>(
            context,
            MaterialPageRoute(builder: (context) => const AddEditScreen()),
          );

          if (!mounted) return;

          if (newRecipe != null) {
            await saveChange(
              firestoreService.addRecipe(newRecipe),
              'Receita adicionada com sucesso!',
            );
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
