class Ingredient {
  final String name;
  final String quantity;
  const Ingredient(this.name, [this.quantity = '']);
  String get label => '$quantity $name'.trim();
  Map<String, String> toMap() => {'name': name, 'quantity': quantity};

  // Keep the text field readable by Project 1. Prefer its value if an older
  // client edited the text after the structured rows were saved.
  static List<Ingredient> read(Map<String, dynamic> data) {
    final raw = data['ingredients'];
    final rows = data['ingredientRows'];
    if (rows is List) {
      final items = [
        for (final entry in rows.whereType<Map>())
          if (entry['name'] is String)
            Ingredient(entry['name'], entry['quantity']?.toString() ?? ''),
      ];
      if (items.isNotEmpty &&
          (raw == null || raw == items.map((i) => i.label).join('\n'))) {
        return items;
      }
    }
    if (raw is! String) return [];
    // Preserve decimal commas, e.g. 1,5 l. Never guess a unit from free text.
    return raw
        .split(RegExp(r'\r?\n|,(?!\d)'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .map((s) => Ingredient(s))
        .toList();
  }
}
