import 'package:flutter_test/flutter_test.dart';
import 'package:projeto1/models/recipe.dart';
import 'package:projeto1/models/weekly_plan.dart';
import 'package:projeto1/models/ingredient.dart';

void main() {
  test('Only the right recipes appear for breakfast and snacks', () {
    expect(categories.where((c) => fitsMeal('breakfast', c)), [
      'Pequeno-almoço',
    ]);
    expect(categories.where((c) => fitsMeal('snack', c)), ['Lanche']);
    expect(fitsMeal('breakfast', 'Almoço'), isFalse);
  });
  test('Lunch and dinner share one category including legacy names', () {
    for (final c in ['Almoço', 'Jantar', 'Almoço/Jantar']) {
      expect(fitsMeal('lunch', c), isTrue);
      expect(fitsMeal('dinner', c), isTrue);
      expect(
        Recipe(
          name: 'Lasanha',
          category: c,
          cookingTime: 45,
          items: [],
          instructions: 'Teste',
        ).toFirestore()['category'],
        mainMeal,
      );
    }
    expect(fitsMeal('lunch', 'Sobremesa'), isFalse);
    expect(fitsMeal('dinner', 'Pequeno-almoço'), isFalse);
  });
  test('Missing amounts do not become numeric quantities', () {
    expect(
      shoppingList([const Ingredient('Massa'), const Ingredient('Massa')])
          .single
          .displayLabel,
      '2 utilizações sem quantidade indicada',
    );
  });
}
