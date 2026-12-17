import 'dart:convert';

import 'ingredient.dart';

DateTime shiftDay(DateTime d, int offset) =>
    DateTime(d.year, d.month, d.day + offset);
DateTime monday(DateTime d) => shiftDay(d, 1 - d.weekday);
String dayId(DateTime d) => d.toIso8601String().substring(0, 10);
const slots = {
  'breakfast': 'Pequeno-almoço',
  'lunch': 'Almoço',
  'snack': 'Lanche',
  'dinner': 'Jantar',
};
typedef Plan = Map<String, Map<String, String>>;

class ShoppingItem {
  final String name;
  final List<String> quantities;
  ShoppingItem(this.name, this.quantities);
  // A changed total needs a fresh check mark.
  String get key => jsonEncode([name.toLowerCase(), quantities]);
  String get label => quantities.join(' + ');
  String get displayLabel => label
      .replaceAllMapped(
        RegExp(r'(\d+) × sem quantidade'),
        (m) => '${m[1]} utilizações sem quantidade indicada',
      )
      .replaceAll(RegExp('^sem quantidade\$'), 'Quantidade por indicar');
}

String _number(num value) => value
    .toStringAsFixed(6)
    .replaceFirst(RegExp(r'\.?0+$'), '')
    .replaceAll('.', ',');

List<ShoppingItem> shoppingList(Iterable<Ingredient> ingredients) {
  final names = <String, String>{};
  final totals = <String, Map<String, double>>{};
  final other = <String, Map<String, int>>{};
  for (final item in ingredients) {
    final name = item.name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) continue;
    final id = name.toLowerCase();
    names.putIfAbsent(id, () => name);
    final q = item.quantity.trim();
    final match = RegExp(
      r'^(\d+(?:[.,]\d+)?)\s*(kg|g|l|ml|cl|un\.?|unidades?)?$',
      caseSensitive: false,
    ).firstMatch(q);
    if (match == null) {
      final group = other.putIfAbsent(id, () => {});
      final text = q.isEmpty ? 'sem quantidade' : q;
      group[text] = (group[text] ?? 0) + 1;
      continue;
    }
    var amount = double.parse(match[1]!.replaceAll(',', '.'));
    var unit = match[2]?.toLowerCase() ?? '';
    if (unit == 'kg') {
      unit = 'g';
      amount *= 1000;
    }
    if (unit == 'cl') {
      unit = 'ml';
      amount *= 10;
    }
    if (unit == 'l') {
      unit = 'ml';
      amount *= 1000;
    }
    if (unit.startsWith('un')) unit = 'un.';
    final group = totals.putIfAbsent(id, () => {});
    group[unit] = (group[unit] ?? 0) + amount;
  }
  final result = <ShoppingItem>[];
  for (final id in names.keys.toList()..sort()) {
    final parts = <String>[];
    totals[id]?.forEach((unit, value) {
      if (value >= 1000 && (unit == 'g' || unit == 'ml')) {
        parts.add('${_number(value / 1000)} ${unit == "g" ? "kg" : "l"}');
      } else {
        parts.add('${_number(value)} $unit'.trim());
      }
    });
    other[id]?.forEach(
      (text, count) => parts.add(count == 1 ? text : '$count × $text'),
    );
    result.add(ShoppingItem(names[id]!, parts..sort()));
  }
  return result;
}
