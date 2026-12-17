import 'package:flutter_test/flutter_test.dart';
import 'package:projeto1/models/weekly_plan.dart';
import 'package:projeto1/models/ingredient.dart';

void main() {
  test('Semana entre anos e domingo', () {
    final start = monday(DateTime(2027, 1, 3, 15));
    expect(dayId(start), '2026-12-28');
    expect(dayId(shiftDay(start, 7)), '2027-01-04');
  });
  test('Sem refeições', () => expect(shoppingList([]), isEmpty));
  test('Receitas repetidas, maiúsculas e espaços', () {
    final item = shoppingList([
      const Ingredient('Arroz', '120 g'),
      const Ingredient(' arroz ', '120g'),
    ]).single;
    expect(item.label, '240 g');
  });
  test('Converte apenas unidades compatíveis', () {
    final item = shoppingList([
      const Ingredient('Leite', '0,5 l'),
      const Ingredient('Leite', '50 cl'),
      const Ingredient('Leite', '100 g'),
    ]).single;
    expect(item.quantities, containsAll(['1 l', '100 g']));
  });
  test('Texto e quantidades vazias', () {
    final item = shoppingList([
      const Ingredient('Sal', 'q.b.'),
      const Ingredient('Sal', 'q.b.'),
      const Ingredient('Sal'),
    ]).single;
    expect(item.quantities, containsAll(['2 × q.b.', 'sem quantidade']));
  });
  test('Compras alteradas precisam de nova confirmação', () {
    const egg = Ingredient('Ovo', '1 un.');
    expect(
      shoppingList([egg]).single.key,
      isNot(shoppingList([egg, egg]).single.key),
    );
    expect(shoppingList([egg, egg]).single.label, '2 un.');
  });
}
