import 'ingredient.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

const mainMeal = 'Almoço/Jantar';
const categories = ['Pequeno-almoço', mainMeal, 'Lanche', 'Sobremesa'];

String recipeCategory(String value) {
  switch (value.trim().toLowerCase()) {
    case 'almoço':
    case 'almoco':
    case 'jantar':
    case 'almoço / jantar':
    case 'almoço/jantar':
      return mainMeal;
    default:
      return value.trim();
  }
}

String slotCategory(String slot) => switch (slot) {
  'breakfast' => 'Pequeno-almoço',
  'lunch' || 'dinner' => mainMeal,
  'snack' => 'Lanche',
  _ => throw ArgumentError('Refeição desconhecida'),
};

bool fitsMeal(String slot, String category) =>
    slotCategory(slot) == recipeCategory(category);

class Recipe {
  final String id;
  final String name;
  final String category;
  final int cookingTime;
  final List<Ingredient> items;
  String get ingredients => items.map((i) => i.label).join('\n');
  final String instructions;
  bool isFavorite;

  Recipe({
    this.id = '',
    required this.name,
    required String category,
    required this.cookingTime,
    required this.items,
    required this.instructions,
    this.isFavorite = false,
  }) : category = recipeCategory(category);

  factory Recipe.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Recipe(
      id: doc.id,
      name: data['name'] ?? '',
      category: data['category'] ?? '',
      cookingTime: data['cookingTime'] ?? 0,
      items: Ingredient.read(data),
      instructions: data['instructions'] ?? '',
      isFavorite: data['isFavorite'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'category': category,
      'cookingTime': cookingTime,
      'ingredients': ingredients,
      'ingredientRows': items.map((i) => i.toMap()).toList(),
      'instructions': instructions,
      'isFavorite': isFavorite,
    };
  }
}
