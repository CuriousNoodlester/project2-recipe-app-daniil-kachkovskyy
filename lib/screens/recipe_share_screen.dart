import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/recipe.dart';
import '../services/recipe_qr.dart';

class ShareRecipeScreen extends StatelessWidget {
  final Recipe recipe;
  const ShareRecipeScreen(this.recipe, {super.key});
  @override
  Widget build(BuildContext context) {
    final code = RecipeQr.encode(recipe);
    final valid = RecipeQr.parse(code) != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Partilhar receita')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(recipe.name, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            if (!valid)
              const Text(
                'Verifica os campos da receita ou reduz o tamanho do texto.',
              )
            else ...[
              if (code.length <= 1500) ...[
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: QrImageView(
                        data: code,
                        backgroundColor: Colors.white,
                        padding: const EdgeInsets.all(24),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'No outro telemóvel, abre o Plated e toca em Ler receita no ecrã inicial.',
                ),
              ] else
                const Text(
                  'Esta receita é demasiado longa para um QR. Copia o código e envia-o por mensagem.',
                ),
              const SizedBox(height: 12),
              const Text(
                'A partilha inclui os ingredientes, as quantidades e a preparação.',
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.copy),
                label: const Text('Copiar código da receita'),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: code));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Código copiado.')),
                    );
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ReadRecipeScreen extends StatefulWidget {
  const ReadRecipeScreen({super.key});
  @override
  State<ReadRecipeScreen> createState() => _ReadRecipeScreenState();
}

class _ReadRecipeScreenState extends State<ReadRecipeScreen> {
  Recipe? preview;
  bool invalid = false;
  void read(String? code) {
    if (!mounted || preview != null) return;
    final result = RecipeQr.parse(code?.trim() ?? '');
    if (result == null && invalid) return;
    setState(() {
      preview = result;
      invalid = result == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final recipe = preview;
    return Scaffold(
      appBar: AppBar(
        title: Text(recipe == null ? 'Ler receita' : 'Receita recebida'),
      ),
      body: SafeArea(
        child: recipe == null
            ? Column(
                children: [
                  Expanded(
                    child: MobileScanner(
                      onDetect: (capture) {
                        for (final barcode in capture.barcodes) {
                          if (barcode.rawValue?.startsWith(RecipeQr.prefix) ==
                              true) {
                            read(barcode.rawValue);
                            return;
                          }
                        }
                        if (capture.barcodes.isNotEmpty) read(null);
                      },
                      errorBuilder: (ctx, e) => const Center(
                        child: Text(
                          'Câmara indisponível. Podes colar o código.',
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      invalid ? 'Código inválido. Usa uma receita do Plated.' : 'Aponta a câmara para o QR de uma receita do Plated.',
                    ),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.content_paste),
                    label: const Text('Colar código'),
                    onPressed: () async {
                      final data = await Clipboard.getData(
                        Clipboard.kTextPlain,
                      );
                      read(data?.text);
                    },
                  ),
                ],
              )
            : RecipePreview(recipe),
      ),
    );
  }
}

class RecipePreview extends StatelessWidget {
  final Recipe recipe;
  const RecipePreview(this.recipe, {super.key});
  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleLarge;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(recipe.name, style: style),
        Text('${recipe.category} · ${recipe.cookingTime} min'),
        const SizedBox(height: 20),
        Text('Ingredientes', style: style),
        for (final item in recipe.items) Text('• ${item.label}'),
        const SizedBox(height: 20),
        Text('Preparação', style: style),
        Text(recipe.instructions),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => Navigator.pop(context, recipe),
          child: const Text('Guardar cópia'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}
