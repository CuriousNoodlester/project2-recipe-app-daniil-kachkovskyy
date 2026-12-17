import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/firestore_service.dart';
import '../services/recommendations.dart';
import '../models/recipe.dart';
import 'add_edit_screen.dart';
import 'detail_screen.dart';

class PantryScreen extends StatefulWidget {
  const PantryScreen({super.key});
  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  final have = TextEditingController();
  final avoid = TextEditingController();
  final preferences = <String>{};
  late final service = context.read<FirestoreService>();
  late final recipes = service.getRecipes();
  late final settings = service.recipesCollection.parent!
      .collection('settings')
      .doc('pantry');
  bool loading = true, saving = false, failed = false;
  @override
  void initState() {
    super.initState();
    restore();
  }

  @override
  void dispose() {
    have.dispose();
    avoid.dispose();
    super.dispose();
  }

  Future<void> restore() async {
    try {
      final data = (await settings.get().timeout(const Duration(seconds: 7)))
          .data();
      if (!mounted) return;
      have.text = data?['have'] ?? '';
      avoid.text = data?['avoid'] ?? '';
      preferences.addAll(
        (data?['preferences'] as List? ?? []).whereType<String>().where(
          filters.containsKey,
        ),
      );
    } catch (_) {
      failed = true;
    }
    if (!mounted) return;
    setState(() {
      loading = false;
    });
  }

  Future<void> save() async {
    setState(() {
      saving = true;
    });
    var text = 'Despensa e preferências guardadas.';
    try {
      await settings
          .set({
            'have': have.text.trim(),
            'avoid': avoid.text.trim(),
            'preferences': preferences.toList(),
          })
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      text = 'Gravação não confirmada. Verifica a ligação e as regras.';
    }
    if (!mounted) return;
    setState(() {
      saving = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> open(Suggestion s) async {
    if (s.changes.isEmpty) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DetailScreen(recipe: s.recipe)),
      );
      return;
    }
    final copy = await Navigator.push<Recipe>(
      context,
      MaterialPageRoute(builder: (_) => AddEditScreen(recipe: s.draft())),
    );
    if (mounted && copy != null) Navigator.pop(context, copy);
  }

  Widget card(Suggestion s, bool usePantry) {
    final r = s.recipe;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(r.name, style: Theme.of(context).textTheme.titleMedium),
            Text('${r.category} · ${r.cookingTime} min'),
            if (usePantry) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(value: s.score),
              const SizedBox(height: 6),
              Text(
                '${s.matched} de ${r.items.length} ingredientes disponíveis${s.changes.isEmpty ? "" : " após troca"}',
              ),
              if (s.missing.isNotEmpty) Text('Falta: ${s.missing.join(", ")}'),
            ],
            if (s.changes.isNotEmpty) ...[
              const Divider(),
              for (final e in s.changes.entries)
                Text(
                  '${r.items[e.key].name} → ${e.value}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              const Text(
                'Revê as quantidades e adapta a preparação antes de guardar a cópia.',
              ),
            ],
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => open(s),
                child: Text(
                  s.changes.isEmpty ? 'Ver receita' : 'Adaptar cópia',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Despensa'),
      actions: [
        TextButton(
          onPressed: loading || saving || failed ? null : save,
          child: Text(saving ? 'A guardar…' : 'Guardar'),
        ),
      ],
    ),
    body: SafeArea(
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<List<Recipe>>(
              stream: recipes,
              builder: (context, snapshot) {
                final suggestions = suggest(
                  snapshot.data ?? [],
                  have.text,
                  avoid.text,
                  preferences,
                );
                final active = terms(have.text).isNotEmpty;
                final visible = suggestions
                    .where((s) => !active || s.matched > 0)
                    .toList();
                return ListView(
                  padding: const EdgeInsets.all(16),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    if (failed)
                      const Text(
                        'Não foi possível ler as preferências. Podes experimentar sugestões sem guardar. Verifica as regras e volta a abrir.',
                      ),
                    Text(
                      'O que tens em casa?',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Separa os ingredientes por vírgulas. Deixa em branco para usar apenas as preferências.',
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: have,
                      maxLength: 1500,
                      minLines: 1,
                      maxLines: 3,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Tenho em casa',
                        hintText: 'Arroz, frango, azeite',
                        counterText: '',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: avoid,
                      maxLength: 1500,
                      minLines: 1,
                      maxLines: 2,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Prefiro evitar',
                        hintText: 'Cebola, cogumelos',
                        counterText: '',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final f in filters.keys)
                          FilterChip(
                            label: Text(f),
                            selected: preferences.contains(f),
                            onSelected: (yes) => setState(() {
                              if (yes) {
                                preferences.add(f);
                              } else {
                                preferences.remove(f);
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Sugestões por palavras-chave, sem verificar quantidades ou alergénios. Confirma os ingredientes e os rótulos.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Divider(height: 28),
                    Text(
                      'Sugestões · ${visible.length}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (snapshot.hasError)
                      const Text('Erro ao carregar as receitas.')
                    else if (!snapshot.hasData)
                      const LinearProgressIndicator()
                    else if (visible.isEmpty)
                      const Text(
                        'Sem correspondências. Experimenta outros ingredientes ou guarda mais receitas.',
                      )
                    else
                      for (final s in visible) card(s, active),
                  ],
                );
              },
            ),
    ),
  );
}
