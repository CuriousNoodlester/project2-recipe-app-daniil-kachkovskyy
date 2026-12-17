import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:projeto1/services/api_service.dart';
import 'package:projeto1/screens/discover_screen.dart';

void main() {
  test('Pesquisa por nome e medidas', () async {
    final client = MockClient((request) async {
      expect(request.url.queryParameters['s'], 'rice');
      return http.Response(
        '{"meals":[{"strMeal":"Rice","strIngredient1":"Rice","strMeasure1":"50 g"}]}',
        200,
      );
    });
    final meals = await ApiService.fetch(' rice ', client: client);
    expect(meals.single.ingredients, '50 g Rice');
  });
  test('Pesquisa sem resultados', () async {
    final client = MockClient(
      (_) async => http.Response('{"meals":null}', 200),
    );
    expect(await ApiService.fetch('xyz', client: client), isEmpty);
  });
  test('Falha HTTP', () async {
    final client = MockClient((_) async => http.Response('', 503));
    await expectLater(
      ApiService.fetch('rice', client: client),
      throwsException,
    );
  });
  testWidgets('Surpreende-me atualiza o resultado em cada toque', (
    tester,
  ) async {
    // Preparar sugestões locais sem depender da rede.
    final client = MockClient(
      (_) async => http.Response(
        '{"meals":[{"strMeal":"Rice"},{"strMeal":"Soup"},{"strMeal":"Cake"}]}',
        200,
      ),
    );
    await ApiService.fetch('', random: true, client: client);
    await tester.pumpWidget(const MaterialApp(home: DiscoverScreen()));
    String? previous;
    for (int i = 0; i < 8; i++) {
      await tester.tap(find.text('Surpreende-me'));
      await tester.pumpAndSettle();
      final title = tester
          .widget<Text>(
            find.descendant(
              of: find.byType(ListTile),
              matching: find.byType(Text),
            ),
          )
          .data;
      expect(title, isNot(previous));
      previous = title;
    }
  });
}
