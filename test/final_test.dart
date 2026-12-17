import 'package:projeto1/models/recipe.dart';
import 'package:projeto1/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:projeto1/screens/recipe_share_screen.dart';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart';
import 'package:projeto1/services/api_cache.dart';
import 'package:projeto1/services/recipe_qr.dart';
import 'package:projeto1/models/ingredient.dart';
import 'package:projeto1/services/nutrition_service.dart';

void main() {
  final recipe = Recipe(
    id: 'private',
    name: 'Salmão',
    category: mainMeal,
    cookingTime: 20,
    items: [
      const Ingredient('Limão', '1 un.'),
      const Ingredient('Salmão', '250 g'),
    ],
    instructions: 'Temperar e assar.',
    isFavorite: true,
  );
  test('Theme preference survives a round trip', () {
    for (final mode in ThemeMode.values) {
      expect(SettingsProvider.decode(mode.name), mode);
    }
    expect(SettingsProvider.decode(null), ThemeMode.system);
  });
  test('QR shares only the recipe and preserves quantities', () {
    final copy = RecipeQr.parse(RecipeQr.encode(recipe))!;
    expect(copy.id, isEmpty);
    expect(copy.isFavorite, isFalse);
    expect(copy.ingredients, recipe.ingredients);
    expect(copy.name, recipe.name);
    expect(copy.category, recipe.category);
    expect(copy.cookingTime, recipe.cookingTime);
    expect(copy.instructions, recipe.instructions);
    expect(RecipeQr.parse('PLATED1:!!!'), isNull);
    expect(RecipeQr.parse('P1:banana'), isNull);
  });
  testWidgets('Full recipe QR renders and shows the copy option', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: ShareRecipeScreen(recipe)));
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Copiar código da receita'), 150);
    expect(find.text('Copiar código da receita'), findsOneWidget);
  });
  testWidgets('Preview before saving', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: RecipePreview(recipe))),
    );
    expect(find.text('Guardar cópia'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);
  });
  test('Reuse cache without storing USDA key', () async {
    final dir = await Directory.systemTemp.createTemp();
    addTearDown(() => dir.delete(recursive: true));
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return Response('{"ok":1}', 200);
    });
    for (int i = 0; i < 2; i++) {
      await ApiCache(
        dir,
      ).get(Uri.parse('https://example.org/a?api_key=SECRET'), client: client);
    }
    expect(calls, 1);
    expect(
      await (dir.listSync().single as File).readAsString(),
      isNot(contains('SECRET')),
    );
  });
  test('USDA gram scaling and missing values', () async {
    final client = MockClient(
      (_) async => Response(
        '{"foods":[{"description":"Egg","foodNutrients":[{"nutrientId":1008,"unitName":"KCAL","value":150},{"nutrientId":1003,"unitName":"g","value":12}]}]}',
        200,
      ),
    );
    final food = (await NutritionService.search('egg', client: client)).single;
    expect(food.scaled(food.protein, 150), 18);
    expect(food.carbs, isNull);
  });
}
