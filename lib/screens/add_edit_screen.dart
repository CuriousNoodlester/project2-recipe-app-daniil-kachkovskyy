import '../widgets/ingredient_fields.dart';
import '../models/ingredient.dart';
import 'scanner_screen.dart';

import 'package:flutter/material.dart';

import '../models/recipe.dart';

class AddEditScreen extends StatefulWidget {
  final Recipe? recipe;

  const AddEditScreen({super.key, this.recipe});

  @override
  State<AddEditScreen> createState() => _AddEditScreenState();
}

class _AddEditScreenState extends State<AddEditScreen> {
  final formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final timeController = TextEditingController();
  final rows = <IngredientDraft>[];
  final instructionsController = TextEditingController();

  String? selectedCategory;

  @override
  void initState() {
    super.initState();
    for (final item in widget.recipe?.items ?? <Ingredient>[]) {
      rows.add(IngredientDraft(item));
    }
    if (rows.isEmpty) rows.add(IngredientDraft());

    if (widget.recipe != null) {
      final recipe = widget.recipe!;

      nameController.text = recipe.name;
      if (recipe.cookingTime > 0) {
        timeController.text = recipe.cookingTime.toString();
      }

      instructionsController.text = recipe.instructions;
      if (categories.contains(recipe.category)) {
        selectedCategory = recipe.category;
      }
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    timeController.dispose();
    for (final row in rows) {
      row.dispose();
    }
    instructionsController.dispose();
    super.dispose();
  }

  Future<void> saveRecipe() async {
    if (!formKey.currentState!.validate()) {
      return;
    }

    if (widget.recipe?.id.isNotEmpty == true) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Guardar alterações'),
            content: const Text(
              'Tem a certeza de que pretende guardar as alterações?',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context, false);
                },
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(context, true);
                },
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      );

      if (confirm != true) return;
    }

    if (!mounted) return;

    final recipe = Recipe(
      id: widget.recipe?.id ?? '',
      name: nameController.text.trim(),
      category: selectedCategory!,
      cookingTime: int.parse(timeController.text),
      items: rows.map((row) => row.value).toList(),
      instructions: instructionsController.text.trim(),
      isFavorite: widget.recipe?.isFavorite ?? false,
    );

    Navigator.pop(context, recipe);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.recipe == null
              ? 'Nova receita'
              : widget.recipe!.id.isEmpty
              ? 'Importar receita'
              : 'Editar receita',
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),

        child: Form(
          key: formKey,

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: nameController,

                decoration: const InputDecoration(
                  labelText: 'Nome da receita',
                  border: OutlineInputBorder(),
                ),

                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Introduza o nome da receita';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Categoria',
                  border: OutlineInputBorder(),
                ),

                items: categories.map((category) {
                  return DropdownMenuItem(
                    value: category,
                    child: Text(category),
                  );
                }).toList(),

                onChanged: (value) {
                  selectedCategory = value;
                },

                validator: (value) {
                  if (value == null) {
                    return 'Selecione uma categoria';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: timeController,
                keyboardType: TextInputType.number,

                decoration: const InputDecoration(
                  labelText: 'Tempo de preparação',
                  suffixText: 'min',
                  border: OutlineInputBorder(),
                ),

                validator: (value) {
                  final time = int.tryParse(value ?? '');

                  if (time == null || time <= 0) {
                    return 'Introduza um tempo válido';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              Text(
                'Ingredientes',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Quantidade opcional · 150 g, 330 ml, 2 un. ou q.b.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              for (final row in rows)
                Padding(
                  key: ObjectKey(row),
                  padding: const EdgeInsets.only(bottom: 12),
                  child: IngredientFields(
                    draft: row,
                    onRemove: rows.length == 1
                        ? null
                        : () {
                            setState(() => rows.remove(row));
                            row.dispose();
                          },
                  ),
                ),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () => setState(() {
                      rows.add(IngredientDraft());
                    }),
                    icon: const Icon(Icons.add),
                    label: const Text('Adicionar linha'),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Ler código'),
                    onPressed: () async {
                      FocusScope.of(context).unfocus();
                      final item = await Navigator.push<Ingredient>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ScannerScreen(),
                        ),
                      );
                      if (!mounted || item == null) return;
                      final index = rows.indexWhere((r) => r.empty);
                      setState(() {
                        if (index < 0) {
                          rows.add(IngredientDraft(item));
                        } else {
                          rows[index].name.text = item.name;
                          rows[index].quantity.text = item.quantity;
                        }
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: instructionsController,
                maxLines: 6,

                decoration: const InputDecoration(
                  labelText: 'Preparação',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),

                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Introduza a preparação';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 24),

              FilledButton(onPressed: saveRecipe, child: const Text('Guardar')),

              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
