import 'api_cache.dart';
import '../models/ingredient.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;

class Meal {
  final String name, photo, instructions;
  final List<Ingredient> items;
  String get ingredients => items.map((i) => i.label).join('\n');
  const Meal(this.name, this.photo, this.items, this.instructions);

  factory Meal.fromJson(Map<String, dynamic> data) {
    String field(String key) => (data[key] as String? ?? '').trim();
    final name = field('strMeal');
    if (name.isEmpty) throw const FormatException();
    final ingredients = <Ingredient>[];
    for (int i = 1; i <= 20; i++) {
      final ingredient = field('strIngredient$i');
      if (ingredient.isEmpty) continue;
      final measure = field('strMeasure$i');
      ingredients.add(Ingredient(ingredient, measure));
    }
    return Meal(
      name,
      field('strMealThumb'),
      ingredients,
      field('strInstructions'),
    );
  }
}

class ApiService {
  static final _deck = <Meal>[];
  static Future<List<Meal>>? _pool;
  static String? _lastName;

  static Future<List<Meal>> fetch(
    String query, {
    bool random = false,
    http.Client? client,
  }) async {
    if (!random) return _request({'s': query.trim()}, client);

    // Share the download even if the button is tapped several times quickly.
    final pending = _pool ??= _loadPool(client);
    try {
      final meals = await pending;
      if (_deck.isEmpty) {
        _deck.addAll(meals);
        _deck.shuffle();
        if (_deck.last.name == _lastName) {
          _deck.insert(0, _deck.removeLast());
        }
      }
      final next = _deck.removeLast();
      _lastName = next.name;
      return [next];
    } catch (_) {
      if (identical(_pool, pending)) _pool = null;
      rethrow;
    }
  }

  static Future<List<Meal>> _loadPool(http.Client? client) async {
    final letters = 'abcdefghilmnprst'.split('')..shuffle();
    final meals = <String, Meal>{};
    await Future.wait(
      letters.take(3).map((letter) async {
        try {
          for (final meal in await _request({'f': letter}, client)) {
            meals[meal.name.toLowerCase()] = meal;
          }
        } on Exception {
          // Other letters may still return enough suggestions.
        }
      }),
    );
    if (meals.length < 2) {
      throw Exception('Sem receitas suficientes. Tenta novamente.');
    }
    return meals.values.toList();
  }

  static Future<List<Meal>> _request(
    Map<String, String> params,
    http.Client? client,
  ) async {
    final uri = Uri.https(
      'www.themealdb.com',
      '/api/json/v1/1/search.php',
      params,
    );
    final response =
        await (client == null ? ApiCache.shared.get(uri) : client.get(uri))
            .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! Map || !data.containsKey('meals')) {
      throw const FormatException();
    }
    if (data['meals'] == null) return [];
    return (data['meals'] as List).map((item) => Meal.fromJson(item)).toList();
  }
}
