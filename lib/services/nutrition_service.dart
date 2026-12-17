import 'dart:convert';

import 'package:http/http.dart' as http;

double? grams(String text) {
  final m = RegExp(
    r'^(\d+(?:[.,]\d+)?)\s*(kg|g)$',
    caseSensitive: false,
  ).firstMatch(text.trim());
  if (m == null) return null;
  final n = double.tryParse(m[1]!.replaceAll(',', '.'));
  if (n == null || !n.isFinite || n <= 0) return null;
  return n * (m[2]!.toLowerCase() == 'kg' ? 1000 : 1);
}

class FoodEnergy {
  final String name;
  final double kcal100;
  const FoodEnergy(this.name, this.kcal100);
  double forWeight(double weight) => kcal100 * weight / 100;
}

class NutritionService {
  static const names = {
    'massa': 'pasta',
    'massa para lasanha': 'lasagna noodles',
    'frango': 'chicken',
    'peito de frango': 'chicken breast',
    'arroz': 'rice',
    'água': 'water',
    'sal': 'salt',
    'azeite': 'olive oil',
    'avelã': 'hazelnuts',
    'salmão': 'salmon',
    'queijo ralado': 'grated cheese',
    'ovo': 'egg',
    'ovos': 'eggs',
    'aveia': 'oats',
    'leite': 'milk',
    'vitela': 'veal',
    'limão': 'lemon',
  };
  static Future<List<FoodEnergy>> search(
    String query, {
    http.Client? client,
  }) async {
    final uri = Uri.https('api.nal.usda.gov', '/fdc/v1/foods/search', {
      'api_key': const String.fromEnvironment(
        'USDA_KEY',
        defaultValue: 'DEMO_KEY',
      ),
      'query': query.trim(),
      'dataType': 'SR Legacy',
      'pageSize': '12',
    });
    final response = await (client == null ? http.get(uri) : client.get(uri))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode == 429) {
      throw StateError('Limite de pedidos atingido. Tenta mais tarde.');
    }
    if (response.statusCode != 200) throw const FormatException();
    final foods = jsonDecode(utf8.decode(response.bodyBytes))['foods'] as List;
    final options = <FoodEnergy>[];
    for (final food in foods) {
      for (final nutrient in (food['foodNutrients'] as List? ?? [])) {
        if (nutrient['nutrientId'] == 1008 &&
            nutrient['unitName'].toString().toUpperCase() == 'KCAL' &&
            nutrient['value'] is num) {
          options.add(
            FoodEnergy(
              food['description'],
              (nutrient['value'] as num).toDouble(),
            ),
          );
          break;
        }
      }
    }
    return options;
  }
}
