import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto1/models/ingredient.dart';
import 'package:projeto1/models/recipe.dart';
import 'package:projeto1/screens/add_edit_screen.dart';
import 'package:projeto1/services/api_service.dart';
import 'package:projeto1/widgets/ingredient_fields.dart';

void main() {
  test('Legacy recipes and decimal commas', () {
    expect(
      Ingredient.read({'ingredients': 'Pepsi, Arroz\n1,5 l de água'})
          .map((i) => i.name),
      ['Pepsi', 'Arroz', '1,5 l de água'],
    );
  });
  test('Save quantities and read back', () {
    final data = Recipe(
      name: 'Teste',
      category: 'Almoço',
      cookingTime: 5,
      items: const [Ingredient('Pepsi', '330 ml'), Ingredient('Sal')],
      instructions: 'Misturar',
    ).toFirestore();
    expect(data['ingredients'], '330 ml Pepsi\nSal');
    expect(Ingredient.read(data).first.quantity, '330 ml');
    expect(Ingredient.read(data).last.name, 'Sal');
  });
  test('Import measurements separately', () {
    final meal = Meal.fromJson({
      'strMeal': 'Rice',
      'strIngredient1': 'Rice',
      'strMeasure1': '150 g',
    });
    expect(meal.items.single.quantity, '150 g');
    expect(meal.items.single.name, 'Rice');
  });
  testWidgets('Add and remove ingredient rows without shifting values', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: AddEditScreen()));
    final rows = find.byType(IngredientFields);
    expect(rows, findsOneWidget);
    await tester.ensureVisible(find.text('Adicionar linha'));
    await tester.tap(find.text('Adicionar linha'));
    await tester.pumpAndSettle();
    expect(rows, findsNWidgets(2));
    final fields = find.descendant(
      of: rows.last,
      matching: find.byType(TextFormField),
    );
    await tester.enterText(fields.first, 'Pepsi');
    await tester.enterText(fields.last, '330 ml');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Remover ingrediente').first);
    await tester.tap(find.byTooltip('Remover ingrediente').first);
    await tester.pumpAndSettle();
    expect(rows, findsOneWidget);
    expect(find.text('Pepsi'), findsOneWidget);
    expect(find.text('330 ml'), findsOneWidget);
  });
}
