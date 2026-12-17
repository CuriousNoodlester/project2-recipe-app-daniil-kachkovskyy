import 'recipe_share_screen.dart';
import 'media_screen.dart';
import 'nutrition_screen.dart';

import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/firestore_service.dart';

import 'package:flutter/material.dart';

import '../models/recipe.dart';

class DetailScreen extends StatefulWidget {
  final Recipe recipe;
  const DetailScreen({super.key, required this.recipe});
  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late final service = context.read<FirestoreService>();
  late final updates = service.recipesCollection
      .doc(widget.recipe.id)
      .snapshots();
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: updates,
      builder: (context, snapshot) {
        if (snapshot.hasError ||
            (snapshot.hasData && !snapshot.requireData.exists)) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Receita indisponível.')),
          );
        }
        final recipe = snapshot.hasData
            ? Recipe.fromFirestore(snapshot.requireData)
            : widget.recipe;
        return Scaffold(
          appBar: AppBar(
            title: Text(recipe.name),

            actions: [
              IconButton(
                tooltip: 'Partilhar receita',
                icon: const Icon(Icons.qr_code),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ShareRecipeScreen(recipe)),
                ),
              ),
              IconButton(
                icon: Icon(
                  recipe.isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: recipe.isFavorite ? Colors.red : null,
                ),

                onPressed: () {
                  service.toggleFavorite(recipe).catchError((Object error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Erro ao atualizar favoritos.'),
                        ),
                      );
                    }
                  });
                },
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.restaurant),
                    const SizedBox(width: 8),
                    Text(recipe.category),

                    const SizedBox(width: 24),

                    const Icon(Icons.timer),
                    const SizedBox(width: 8),
                    Text('${recipe.cookingTime} min'),
                  ],
                ),

                const SizedBox(height: 14),
                OutlinedButton.icon(
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Fotografias e vídeo'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => MediaScreen(recipe.id)),
                  ),
                ),
                const SizedBox(height: 24),

                const Text(
                  'Ingredientes',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                for (final item in recipe.items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: Text(item.name)),
                        if (item.quantity.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          Flexible(
                            flex: 2,
                            child: Text(
                              item.quantity,
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                const SizedBox(height: 24),

                const Text(
                  'Preparação',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                Text(recipe.instructions),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => NutritionScreen(recipe)),
                  ),
                  icon: const Icon(Icons.calculate_outlined),
                  label: const Text('Calcular nutrientes'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
