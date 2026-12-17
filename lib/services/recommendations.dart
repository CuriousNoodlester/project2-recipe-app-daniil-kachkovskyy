import '../models/recipe.dart';
import '../models/ingredient.dart';

String clean(String text) => text
    .toLowerCase()
    .replaceAll(RegExp('[áàãâ]'), 'a')
    .replaceAll(RegExp('[éêè]'), 'e')
    .replaceAll(RegExp('[íì]'), 'i')
    .replaceAll(RegExp('[óôõò]'), 'o')
    .replaceAll(RegExp('[úü]'), 'u')
    .replaceAll('ç', 'c')
    .replaceAll(RegExp('[^a-z0-9]+'), ' ')
    .trim();

const aliases = {
  'chicken': 'frango',
  'chicken breast': 'peito de frango',
  'rice': 'arroz',
  'pasta': 'massa',
  'eggs': 'ovo',
  'egg': 'ovo',
  'ovos': 'ovo',
  'milk': 'leite',
  'butter': 'manteiga',
  'cheese': 'queijo',
  'cream': 'natas',
  'salmon': 'salmao',
  'fish': 'peixe',
  'tuna': 'atum',
  'turkey': 'peru',
  'pork': 'porco',
  'beef': 'vaca',
  'onion': 'cebola',
  'garlic': 'alho',
  'mushrooms': 'cogumelo',
  'cogumelos': 'cogumelo',
  'oats': 'aveia',
  'flour': 'farinha',
  'olive oil': 'azeite',
  'salt': 'sal',
  'potatoes': 'batata',
  'batatas': 'batata',
  'bananas': 'banana',
  'tomatoes': 'tomate',
  'tomates': 'tomate',
  'yogurt': 'iogurte',
  'ham': 'fiambre',
  'shrimp': 'camarao',
  'prawns': 'camarao',
  'lamb': 'borrego',
};
String canonical(String input) {
  final text = clean(input);
  return aliases[text] ??
      text.split(' ').map((word) => aliases[word] ?? word).join(' ');
}

Set<String> terms(String text) => text
    .split(RegExp(r'[,;\n]'))
    .map(canonical)
    .where((s) => s.isNotEmpty)
    .toSet();
bool containsTerm(String name, String token) => ' $name '.contains(' $token ');

const filters = {
  'Vegetariano': 'frango,peru,vaca,vitela,porco,carne,bacon,fiambre,atum,salmao,peixe,camarao,chourico,borrego,sardinha,linguica,bacalhau,sausage,duck,seafood',
  'Evitar laticínios':
      'leite,queijo,natas,manteiga,iogurte,mozzarella,parmesan,cheddar',
  'Evitar porco': 'porco,bacon,fiambre,chourico,presunto,linguica',
};
const swaps = <String, List<String>>{
  'peito de frango': ['Peito de peru', 'Tofu'],
  'frango': ['Peru', 'Tofu'],
  'peru': ['Frango', 'Tofu'],
  'vaca': ['Lentilhas', 'Tofu'],
  'vitela': ['Peru', 'Tofu'],
  'porco': ['Frango', 'Tofu'],
  'bacon': ['Tofu fumado'],
  'fiambre': ['Peru', 'Tofu fumado'],
  'salmao': ['Atum', 'Tofu'],
  'atum': ['Grão-de-bico'],
  'leite': ['Bebida de aveia', 'Bebida de soja'],
  'natas': ['Creme de soja'],
  'manteiga': ['Azeite'],
  'queijo': ['Levedura nutricional'],
  'iogurte': ['Alternativa de soja'],
  'arroz': ['Quinoa', 'Cuscuz'],
  'massa': ['Arroz', 'Cuscuz'],
  'batata': ['Batata-doce'],
  'azeite': ['Óleo de girassol'],
  'cebola': ['Alho-francês'],
  'cogumelo': ['Curgete'],
};

class Suggestion {
  final Recipe recipe;
  final List<String> missing;
  final Map<int, String> changes;
  final int matched;
  Suggestion(this.recipe, this.missing, this.changes, this.matched);
  double get score => matched / recipe.items.length;
  Recipe draft() => Recipe(
    name: '${recipe.name} (adaptada)',
    category: recipe.category,
    cookingTime: recipe.cookingTime,
    instructions: recipe.instructions,
    items: [
      for (final e in recipe.items.indexed)
        changes.containsKey(e.$1) ? Ingredient(changes[e.$1]!) : e.$2,
    ],
  );
}

List<Suggestion> suggest(
  List<Recipe> recipes,
  String pantry,
  String avoid,
  Set<String> preferences,
) {
  final have = terms(pantry);
  final excluded = {
    ...terms(avoid),
    for (final pref in preferences) ...terms(filters[pref] ?? ''),
  };
  bool available(String name) => have.any((token) => containsTerm(name, token));
  bool blocked(String name) =>
      excluded.any((token) => containsTerm(name, token));
  final results = <Suggestion>[];
  for (final recipe in recipes) {
    if (recipe.items.isEmpty) continue;
    final missing = <String>[];
    final changes = <int, String>{};
    var matched = 0;
    var skip = false;
    for (final entry in recipe.items.indexed) {
      final item = entry.$2;
      final name = canonical(item.name);
      final avoidItem = blocked(name);
      if (!avoidItem && (have.isEmpty || available(name))) {
        if (have.isNotEmpty) matched++;
        continue;
      }
      final key = swaps.keys.where((k) => containsTerm(name, k)).firstOrNull;
      final options = (swaps[key] ?? const <String>[]).where(
        (s) => !blocked(canonical(s)),
      );
      final onHand = options.where((s) => available(canonical(s))).firstOrNull;
      final replacement = onHand ?? (avoidItem ? options.firstOrNull : null);
      if (avoidItem && replacement == null) {
        skip = true;
        break;
      }
      if (replacement != null) changes[entry.$1] = replacement;
      if (onHand != null) {
        matched++;
      } else if (have.isNotEmpty) {
        missing.add(replacement ?? item.name);
      }
    }
    if (!skip) results.add(Suggestion(recipe, missing, changes, matched));
  }
  results.sort((a, b) {
    final score = b.score.compareTo(a.score);
    if (score != 0) return score;
    final changes = a.changes.length.compareTo(b.changes.length);
    if (changes != 0) return changes;
    final missing = a.missing.length.compareTo(b.missing.length);
    return missing != 0 ? missing : a.recipe.name.compareTo(b.recipe.name);
  });
  return results;
}
