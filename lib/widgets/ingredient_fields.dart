import 'package:flutter/material.dart';

import '../models/ingredient.dart';

class IngredientDraft {
  final TextEditingController name, quantity;
  IngredientDraft([Ingredient item = const Ingredient('')])
    : name = TextEditingController(text: item.name),
      quantity = TextEditingController(text: item.quantity);
  Ingredient get value => Ingredient(name.text.trim(), quantity.text.trim());
  bool get empty => value.name.isEmpty && value.quantity.isEmpty;
  void dispose() {
    name.dispose();
    quantity.dispose();
  }
}

class IngredientFields extends StatelessWidget {
  final IngredientDraft draft;
  final VoidCallback? onRemove;
  const IngredientFields({super.key, required this.draft, this.onRemove});
  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder();
    final name = TextFormField(
      controller: draft.name,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.next,
      decoration: const InputDecoration(
        labelText: 'Ingrediente',
        hintText: 'Arroz',
        border: border,
        isDense: true,
      ),
      validator: (v) => (v ?? '').trim().isEmpty ? 'Indica o nome' : null,
    );
    final quantity = TextFormField(
      controller: draft.quantity,
      decoration: const InputDecoration(
        labelText: 'Quantidade',
        hintText: '150 g',
        border: border,
        isDense: true,
      ),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final narrow =
            box.maxWidth < 270 ||
            MediaQuery.textScalerOf(context).scale(14) > 18;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: narrow
                  ? Column(
                      children: [name, const SizedBox(height: 10), quantity],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: name),
                        const SizedBox(width: 8),
                        Expanded(flex: 2, child: quantity),
                      ],
                    ),
            ),
            if (onRemove != null)
              IconButton(
                tooltip: 'Remover ingrediente',
                onPressed: onRemove,
                icon: const Icon(Icons.remove_circle_outline),
              ),
          ],
        );
      },
    );
  }
}
