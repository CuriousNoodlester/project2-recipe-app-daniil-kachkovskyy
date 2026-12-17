import 'storage_service.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/recipe.dart';

class FirestoreService {
  final CollectionReference recipesCollection;
  late final media = StorageService(recipesCollection.parent!.id);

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
    // Keep the recipe if cleanup fails so the operation can be retried.
    final doc = recipesCollection.doc(id);
    final data =
        (await doc.get(const GetOptions(source: Source.server))).data()
            as Map<String, dynamic>?;
    if (data?['hasMedia'] == true) {
      await media.clear(id);
    }
    await doc.delete();
  }

  // Update favourite
  Future<void> toggleFavorite(Recipe recipe) async {
    await recipesCollection.doc(recipe.id).update({
      'isFavorite': !recipe.isFavorite,
    });
  }
}
