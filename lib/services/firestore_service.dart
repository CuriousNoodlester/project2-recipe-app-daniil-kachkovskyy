import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/recipe.dart';

class FirestoreService {
  final CollectionReference recipesCollection;

  FirestoreService(String userId)
    : recipesCollection = FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('recipes');

  // Create
  Future<void> addRecipe(Recipe recipe) async {
    await recipesCollection.add(recipe.toFirestore());
  }

  // Read
  Stream<List<Recipe>> getRecipes() {
    return recipesCollection.orderBy('name').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return Recipe.fromFirestore(doc);
      }).toList();
    });
  }

  // Update
  Future<void> updateRecipe(Recipe recipe) async {
    await recipesCollection.doc(recipe.id).update(recipe.toFirestore());
  }

  // Delete
  Future<void> deleteRecipe(String id) async {
    await recipesCollection.doc(id).delete();
  }

  // Update favourite
  Future<void> toggleFavorite(Recipe recipe) async {
    await recipesCollection.doc(recipe.id).update({
      'isFavorite': !recipe.isFavorite,
    });
  }
}
