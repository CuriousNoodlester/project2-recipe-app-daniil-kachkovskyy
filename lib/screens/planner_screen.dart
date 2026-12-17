import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/recipe.dart';
import '../models/weekly_plan.dart';
import '../services/firestore_service.dart';
import '../services/planner_service.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});
  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  late final source = context.read<FirestoreService>();
  late final planner = PlannerService(source.recipesCollection.parent!.id);
  late final recipes = source.getRecipes();
  DateTime week = monday(DateTime.now());
  late Stream<Plan> plans = planner.watchWeek(week);
  late Stream<Set<String>> checks = planner.checked(week);
  static const days = [
    'Segunda',
    'Terça',
    'Quarta',
    'Quinta',
    'Sexta',
    'Sábado',
    'Domingo',
  ];
  String date(DateTime day) => '${day.day}/${day.month}';
  void move(DateTime day) => setState(() {
    week = monday(day);
    plans = planner.watchWeek(week);
    checks = planner.checked(week);
  });
  void message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> save(Future<void> operation) async {
    try {
      await operation;
    } on StateError catch (e) {
      message(e.message);
    } catch (_) {
      message('Erro ao guardar. Verifica a ligação e as regras do Firestore.');
    }
  }

  Future<void> choose(
    String day,
    String slot,
    String? current,
    Map<String, Recipe> all,
  ) async {
    final choices = all.values
        .where((r) => fitsMeal(slot, r.category))
        .toList();
    if (choices.isEmpty && current == null) {
      message('Cria primeiro uma receita de ${slotCategory(slot)}.');
      return;
    }
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (c) => ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: Text(slots[slot]!, style: Theme.of(c).textTheme.titleLarge),
          ),
          if (current != null)
            ListTile(
              leading: const Icon(Icons.remove_circle_outline),
              title: const Text('Remover do plano'),
              onTap: () => Navigator.pop(c, ''),
            ),
          if (choices.isEmpty)
            const ListTile(title: Text("Sem receitas nesta categoria.")),
          for (final r in choices)
            ListTile(
              title: Text(r.name),
              subtitle: Text('${r.category} · ${r.cookingTime} min'),
              trailing: current == r.id ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(c, r.id),
            ),
        ],
      ),
    );
    if (!mounted || choice == null || choice == current) return;
    await save(
      planner.change(day, slot, current, choice.isEmpty ? null : choice),
    );
  }

  Widget calendar(Plan plan, Map<String, Recipe> all) => ListView.builder(
    key: PageStorageKey(dayId(week)),
    padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
    itemCount: 7,
    itemBuilder: (context, index) {
      final day = shiftDay(week, index);
      final id = dayId(day);
      final items = plan[id] ?? {};
      final today = DateUtils.isSameDay(day, DateTime.now());
      return Card(
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          key: PageStorageKey('day-$id'),
          initiallyExpanded:
              today || (index == 0 && week != monday(DateTime.now())),
          leading: CircleAvatar(
            backgroundColor: today
                ? Theme.of(context).colorScheme.primaryContainer
                : null,
            child: Text('${day.day}'),
          ),
          title: Text('${days[index]}${today ? " · Hoje" : ""}'),
          subtitle: Text(
            items.isEmpty
                ? 'Sem refeições'
                : items.values
                      .map((key) => all[key]?.name ?? 'Receita indisponível')
                      .join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          children: [
            for (final entry in slots.entries)
              ListTile(
                title: Text(
                  items[entry.key] == null
                      ? 'Escolher receita'
                      : all[items[entry.key]]?.name ?? 'Receita indisponível',
                ),
                subtitle: Text(
                  all[items[entry.key]] != null &&
                          !fitsMeal(entry.key, all[items[entry.key]]!.category)
                      ? "${entry.value} · Rever categoria"
                      : entry.value,
                ),
                trailing: Icon(
                  items[entry.key] == null ? Icons.add : Icons.edit_outlined,
                ),
                onTap: () => choose(id, entry.key, items[entry.key], all),
              ),
          ],
        ),
      );
    },
  );

  Widget shopping(Plan plan, Map<String, Recipe> all) {
    final ids = plan.values.expand((d) => d.values).toList();
    final meals = ids.map((id) => all[id]).whereType<Recipe>().toList();
    final items = shoppingList(meals.expand((r) => r.items));
    return StreamBuilder<Set<String>>(
      key: ValueKey(week),
      stream: checks,
      builder: (context, s) {
        if (s.hasError) return problem();
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final checked = s.requireData;
        final done = items.where((i) => checked.contains(i.key)).length;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (ids.length != meals.length)
              const Text(
                'Há receitas indisponíveis no plano. Os seus ingredientes foram excluídos.',
              ),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Text(
                  'Escolhe as refeições no Plano para gerar a lista desta semana.',
                  textAlign: TextAlign.center,
                ),
              )
            else ...[
              Text(
                '$done de ${items.length} artigos',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: done / items.length),
              const SizedBox(height: 8),
              Text(
                '${meals.length} refeições · Uma receita inteira por refeição.',
              ),
              for (final item in items)
                CheckboxListTile(
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    item.name,
                    style: TextStyle(
                      decoration: checked.contains(item.key)
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  subtitle: Text(item.displayLabel),
                  value: checked.contains(item.key),
                  onChanged: (v) =>
                      save(planner.check(week, [item.key], v == true)),
                ),
              if (done > 0)
                TextButton(
                  onPressed: () => save(
                    planner.check(
                      week,
                      items.map((i) => i.key).toList(),
                      false,
                    ),
                  ),
                  child: const Text('Desmarcar todos'),
                ),
            ],
          ],
        );
      },
    );
  }

  Widget problem() => Center(
    child: TextButton(
      onPressed: () => move(week),
      child: const Text(
        'Erro de leitura. Verifica as regras e toca para repetir.',
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Plano semanal'),
        actions: [
          TextButton(
            onPressed: () => move(DateTime.now()),
            child: const Text('Hoje'),
          ),
        ],
        bottom: const TabBar(
          tabs: [
            Tab(text: 'Plano'),
            Tab(text: 'Compras'),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Semana anterior',
                  onPressed: () => move(shiftDay(week, -7)),
                  icon: const Icon(Icons.chevron_left),
                ),
                Flexible(
                  child: Text(
                    '${date(week)} – ${date(shiftDay(week, 6))} · ${week.year}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Semana seguinte',
                  onPressed: () => move(shiftDay(week, 7)),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Expanded(
              child: StreamBuilder<List<Recipe>>(
                stream: recipes,
                builder: (context, r) {
                  if (r.hasError) return problem();
                  if (!r.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final all = {
                    for (final recipe in r.requireData) recipe.id: recipe,
                  };
                  return StreamBuilder<Plan>(
                    key: ValueKey(week),
                    stream: plans,
                    builder: (context, s) {
                      if (s.hasError) return problem();
                      if (!s.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      return TabBarView(
                        children: [
                          calendar(s.requireData, all),
                          shopping(s.requireData, all),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
