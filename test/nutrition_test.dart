import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart';
import 'package:projeto1/services/nutrition_service.dart';

void main() {
  test('Only explicit mass units', () {
    expect(grams('0,5 kg'), 500);
    expect(grams('20g'), 20);
    expect(grams('10 ml'), isNull);
    expect(grams(''), isNull);
  });
  test('Scale energy from USDA response', () async {
    final client = MockClient(
      (_) async => Response(
        '{"foods":[{"description":"Sample","foodNutrients":[{"nutrientId":1008,"unitName":"KCAL","value":120}]}]}',
        200,
      ),
    );
    expect(
      (await NutritionService.search(
        'example',
        client: client,
      )).single.forWeight(150),
      180,
    );
  });
}
