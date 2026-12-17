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
  int selected = DateTime.now().weekday - 1;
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
    selected = day.weekday - 1;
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

  Widget calendar(Plan plan, Map<String, Recipe> all) {
    final colors = Theme.of(context).colorScheme;
    final day = shiftDay(week, selected);
    final id = dayId(day);
    final meals = plan[id] ?? {};
    const icons = [
      Icons.free_breakfast_outlined,
      Icons.restaurant_outlined,
      Icons.bakery_dining_outlined,
      Icons.dinner_dining_outlined,
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
      children: [
        Row(
          children: List.generate(7, (i) {
            final d = shiftDay(week, i);
            final active = i == selected;
            final hasMeals = plan[dayId(d)]?.isNotEmpty ?? false;
            final ink = active ? colors.onPrimary : colors.onSurface;
            return Expanded(
              child: Semantics(
                selected: active,
                label:
                    '${days[i]}, ${date(d)}${hasMeals ? ", com refeições" : ""}',
                child: Material(
                  color: active ? colors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => setState(() => selected = i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Column(
                        children: [
                          FittedBox(
                            child: Text(
                              days[i].substring(0, 3),
                              style: TextStyle(color: ink, fontSize: 12),
                            ),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            child: Text(
                              '${d.day}',
                              style: TextStyle(
                                color: ink,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: hasMeals ? ink : Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 24, 6, 12),
          child: Text(
            DateUtils.isSameDay(day, DateTime.now())
                ? 'Hoje · ${days[selected]}'
                : days[selected],
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          color: colors.surfaceContainerLow,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (i, entry) in slots.entries.indexed) ...[
                if (i > 0) const Divider(height: 1, indent: 56, endIndent: 16),
                Builder(
                  builder: (context) {
                    final key = meals[entry.key];
                    final r = all[key];
                    return ListTile(
                      minVerticalPadding: 14,
                      leading: Icon(icons[i], color: colors.primary),
                      title: Text(entry.value),
                      subtitle: key == null
                          ? null
                          : Text(
                              r == null
                                  ? 'Receita indisponível'
                                  : fitsMeal(entry.key, r.category)
                                  ? r.name
                                  : '${r.name} · Rever categoria',
                            ),
                      trailing: Icon(
                        key == null ? Icons.add : Icons.chevron_right,
                      ),
                      onTap: () => choose(id, entry.key, key, all),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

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
          IconButton(
            tooltip: 'Limpar semana',
            icon: const Icon(Icons.event_busy_outlined),
            onPressed: () async {
              final start = week;
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Limpar semana?'),
                  content: Text(
                    'Apagar as refeições e as marcações de compras de ${date(start)} a ${date(shiftDay(start, 6))}? As receitas ficam guardadas. Esta ação é irreversível.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancelar'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Limpar'),
                    ),
                  ],
                ),
              );
              if (ok == true && mounted) await save(planner.clearWeek(start));
            },
          ),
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
                  onPressed: () => move(shiftDay(week, selected - 7)),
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
                  onPressed: () => move(shiftDay(week, selected + 7)),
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
