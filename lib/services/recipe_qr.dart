import 'dart:convert';

import '../models/recipe.dart';
import '../models/ingredient.dart';

class RecipeQr {
  static const prefix = 'PLATED1:';
  static String encode(Recipe recipe) {
    final data = [
      recipe.name,
      recipe.category,
      recipe.cookingTime,
      for (final item in recipe.items) [item.name, item.quantity],
      recipe.instructions,
    ];
    return prefix + base64Url.encode(utf8.encode(jsonEncode(data)));
  }

  static Recipe? parse(String code) {
    if (!code.startsWith(prefix) || code.length > 65536) return null;
    try {
      final fields = jsonDecode(
        utf8.decode(base64Url.decode(code.substring(prefix.length))),
      );
      if (fields is! List || fields.length < 5 || fields.length > 204) {
        return null;
      }
      final name = fields[0],
          category = fields[1],
          time = fields[2],
          steps = fields.last;
      if (name is! String ||
          name.trim().isEmpty ||
          !categories.contains(category) ||
          time is! int ||
          time <= 0 ||
          steps is! String ||
          steps.trim().isEmpty) {
        return null;
      }
      final items = <Ingredient>[];
      for (final row in fields.sublist(3, fields.length - 1)) {
        if (row is! List ||
            row.length != 2 ||
            row[0] is! String ||
            row[1] is! String ||
            (row[0] as String).trim().isEmpty) {
          return null;
        }
        items.add(Ingredient(row[0], row[1]));
      }
      return Recipe(
        name: name,
        category: category,
        cookingTime: time,
        items: items,
        instructions: steps,
      );
    } on FormatException {
      return null;
    }
  }
}
