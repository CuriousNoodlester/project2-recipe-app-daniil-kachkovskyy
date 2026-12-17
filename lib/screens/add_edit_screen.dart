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
  final ingredientsController = TextEditingController();
  final instructionsController = TextEditingController();

  String? selectedCategory;

  @override
  void initState() {
    super.initState();

    if (widget.recipe != null) {
      final recipe = widget.recipe!;

      nameController.text = recipe.name;
      if (recipe.cookingTime > 0) {
        timeController.text = recipe.cookingTime.toString();
      }
      ingredientsController.text = recipe.ingredients;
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
    ingredientsController.dispose();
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
      ingredients: ingredientsController.text.trim(),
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

              TextButton.icon(
                onPressed: () async {
                  FocusScope.of(context).unfocus();
                  final item = await Navigator.push<String>(
                    context,
                    MaterialPageRoute(builder: (_) => const ScannerScreen()),
                  );
                  if (!mounted || item == null) return;
                  final old = ingredientsController.text.trimRight();
                  ingredientsController.text = old.isEmpty
                      ? item
                      : '$old\n$item';
                },
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Ler código de barras ou QR'),
              ),
              TextFormField(
                controller: ingredientsController,
                maxLines: 4,

                decoration: const InputDecoration(
                  labelText: 'Ingredientes',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),

                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Introduza os ingredientes';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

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
