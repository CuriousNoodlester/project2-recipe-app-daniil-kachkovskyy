import 'package:flutter_test/flutter_test.dart';
import 'package:projeto1/models/recipe.dart';
import 'package:projeto1/models/ingredient.dart';
import 'package:projeto1/services/recommendations.dart';

Recipe dish(String name, List<String> items) => Recipe(
  name: name,
  category: mainMeal,
  cookingTime: 30,
  items: items.map((s) => Ingredient(s, '100 g')).toList(),
  instructions: 'Cozinhar',
);
void main() {
  final a = dish('A', ['Arroz', 'Frango']);
  final b = dish('B', ['Arroz', 'Ovo', 'Cebola']);
  test('Ranking by pantry coverage', () {
    final result = suggest([b, a], 'ARROZ, chicken', '', {});
    expect(result.first.recipe, a);
    expect(result.first.score, 1);
    expect(result.last.missing, ['Ovo', 'Cebola']);
  });
  test('Vegetarian copy preserves original', () {
    final result = suggest([a], 'tofu, arroz', '', {'Vegetariano'}).single;
    expect(result.draft().items.last.name, 'Tofu');
    expect(result.draft().items.last.quantity, '');
    expect(a.items.last.name, 'Frango');
    expect(result.matched, 2);
  });
  test('Do not propose excluded swaps', () {
    expect(suggest([a], '', 'tofu, peru, frango', {}), isEmpty);
  });
  test('English dairy and term boundaries', () {
    expect(
      suggest(
        [
          dish('Cake', ['Milk']),
        ],
        '',
        '',
        {'Evitar laticínios'},
      ).single.changes[0],
      'Bebida de aveia',
    );
    expect(
      suggest(
        [
          dish('S', ['Salmão']),
        ],
        'sal',
        '',
        {},
      ).single.matched,
      0,
    );
  });
  test('Pantry substitutions and missing ingredients', () {
    final s = suggest([a], 'peru', '', {}).single;
    expect(s.changes[1], 'Peru');
    expect(s.missing, ['Arroz']);
  });
}
