import 'package:flutter/material.dart';

import '../services/nutrition_service.dart';
import '../models/recipe.dart';

class NutritionScreen extends StatefulWidget {
  final Recipe recipe;
  const NutritionScreen(this.recipe, {super.key});
  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  final selected = <int, FoodEnergy>{};
  final weights = <int, double>{};
  @override
  void initState() {
    super.initState();
    for (final item in widget.recipe.items.indexed) {
      final amount = grams(item.$2.quantity);
      if (amount != null) weights[item.$1] = amount;
    }
  }

  Future<void> choose(int i) async {
    final item = widget.recipe.items[i];
    final result = await Navigator.push<(FoodEnergy, double)>(
      context,
      MaterialPageRoute(builder: (_) => FoodLookup(item.name, weights[i])),
    );
    if (!mounted || result == null) return;
    setState(() {
      selected[i] = result.$1;
      weights[i] = result.$2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.recipe.items;
    String total(double? Function(FoodEnergy) read) {
      double value = 0;
      for (final e in selected.entries) {
        final amount = e.value.scaled(read(e.value), weights[e.key]!);
        if (amount == null) return 'sem dados';
        value += amount;
      }
      return '${value.toStringAsFixed(1).replaceAll(".", ",")} g';
    }

    final sum = selected.entries.fold<double>(
      0,
      (n, e) => n + e.value.forWeight(weights[e.key]!),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Nutrição da receita')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              widget.recipe.name,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(
              selected.isEmpty
                  ? 'Por calcular'
                  : '${selected.length == items.length ? "Total estimado" : "Subtotal"} · ${sum.round()} kcal',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            if (selected.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  'Proteína · ${total((f) => f.protein)}\nHidratos de carbono · ${total((f) => f.carbs)}\nGordura · ${total((f) => f.fat)}',
                ),
              ),
            Text(
              '${selected.length} de ${items.length} ingredientes incluídos',
            ),
            const SizedBox(height: 12),
            const Text(
              'Toca em cada ingrediente para confirmar o peso e escolher o alimento equivalente. Distingue cru de cozinhado. Os valores são temporários e referem-se à receita inteira.',
            ),
            for (final entry in items.indexed)
              Card(
                child: ListTile(
                  title: Text(entry.$2.name),
                  subtitle: Text(
                    selected.containsKey(entry.$1)
                        ? '${selected[entry.$1]!.name}\n${weights[entry.$1]} g · ${selected[entry.$1]!.forWeight(weights[entry.$1]!).round()} kcal'
                        : weights.containsKey(entry.$1)
                        ? '${weights[entry.$1]} g · Escolher alimento'
                        : 'Indicar peso em gramas',
                  ),
                  onTap: () => choose(entry.$1),
                  trailing: selected.containsKey(entry.$1)
                      ? IconButton(
                          tooltip: 'Excluir do cálculo',
                          onPressed: () => setState(() {
                            selected.remove(entry.$1);
                          }),
                          icon: const Icon(Icons.close),
                        )
                      : const Icon(Icons.chevron_right),
                ),
              ),
            const Text(
              'Fonte: USDA FoodData Central · SR Legacy. Apenas o termo pesquisado é enviado ao serviço.',
            ),
          ],
        ),
      ),
    );
  }
}

class FoodLookup extends StatefulWidget {
  final String name;
  final double? weight;
  const FoodLookup(this.name, this.weight, {super.key});
  @override
  State<FoodLookup> createState() => _FoodLookupState();
}

class _FoodLookupState extends State<FoodLookup> {
  late final query = TextEditingController(
    text: NutritionService.names[widget.name.toLowerCase()] ?? widget.name,
  );
  late final amount = TextEditingController(text: widget.weight?.toString());
  Future<List<FoodEnergy>>? future;
  @override
  void dispose() {
    query.dispose();
    amount.dispose();
    super.dispose();
  }

  void search() {
    if (query.text.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    final request = NutritionService.search(query.text);
    setState(() {
      future = request;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.name)),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Peso na receita',
            suffixText: 'g',
          ),
        ),
        TextField(
          controller: query,
          onSubmitted: (_) => search(),
          decoration: const InputDecoration(labelText: 'Alimento em inglês'),
        ),
        FilledButton(onPressed: search, child: const Text('Pesquisar no USDA')),
        if (future != null)
          FutureBuilder<List<FoodEnergy>>(
            future: future,
            builder: (context, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (s.hasError) {
                return Text(
                  s.error is StateError ? (s.error as StateError).message : 'Falha na consulta. Verifica a ligação e tenta novamente.',
                );
              }
              if (s.requireData.isEmpty) {
                return const Text(
                  'Sem resultados. Tenta outro termo em inglês.',
                );
              }
              return Column(
                children: [
                  for (final food in s.requireData)
                    ListTile(
                      title: Text(food.name),
                      subtitle: Text('${food.kcal100} kcal / 100 g'),
                      onTap: () {
                        final g = grams('${amount.text.trim()} g');
                        if (g == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Indica o peso em gramas.'),
                            ),
                          );
                          return;
                        }
                        Navigator.pop(context, (food, g));
                      },
                    ),
                ],
              );
            },
          ),
      ],
    ),
  );
}
