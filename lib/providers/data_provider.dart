import 'package:flutter/foundation.dart';

import '../services/firestore_service.dart';
import '../models/recipe.dart';

class DataProvider extends ChangeNotifier {
  final FirestoreService db;
  DataProvider(this.db);
  late Stream<List<Recipe>> recipes = db.getRecipes();
  void retry() {
    recipes = db.getRecipes();
    notifyListeners();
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

  List<Recipe> filteredRecipes(
    List<Recipe> recipes,
    String selectedFilter,
    String searchQuery,
  ) {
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
}
