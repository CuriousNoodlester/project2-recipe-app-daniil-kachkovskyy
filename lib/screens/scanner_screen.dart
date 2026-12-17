import '../widgets/ingredient_fields.dart';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/product_service.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});
  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final draft = IngredientDraft();
  String? scanned;
  bool loading = false;
  String? warning;
  @override
  void dispose() {
    draft.dispose();
    super.dispose();
  }

  Future<void> readCode(BarcodeCapture capture) async {
    if (scanned != null || capture.barcodes.isEmpty) return;
    final code = capture.barcodes.first.rawValue?.trim();
    if (code == null || code.isEmpty) return;
    setState(() {
      scanned = code;
      loading = true;
    });
    try {
      if (code.startsWith('PLATED1:') || code.startsWith('P1:')) {
        warning = 'Para importar uma receita, usa Ler receita no ecrã inicial.';
        return;
      }
      final result = await ProductService.ingredient(code);
      if (!mounted) return;
      draft.name.text = result ?? '';
      if (result == null) {
        warning = 'Produto não encontrado. Escreve o nome do ingrediente.';
      }
    } catch (_) {
      warning = 'Não foi possível consultar o produto. Podes escrever o nome.';
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ler ingrediente')),
    body: SafeArea(
      child: scanned == null
          ? Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Aponta a câmara para o código de barras ou QR. Os códigos de produto são consultados no Open Food Facts.',
                  ),
                ),
                Expanded(
                  child: MobileScanner(
                    onDetect: readCode,
                    errorBuilder: (context, error) => const Center(
                      child: Text(
                        'Câmara indisponível. Verifica a permissão nas definições ou volta ao formulário.',
                      ),
                    ),
                  ),
                ),
              ],
            )
          : loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  warning ?? 'Confirma o ingrediente e acrescenta a quantidade, se quiseres.',
                ),
                const SizedBox(height: 16),
                IngredientFields(draft: draft),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    final value = draft.value;
                    if (value.name.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Indica o ingrediente.')),
                      );
                      return;
                    }
                    Navigator.pop(context, value);
                  },
                  child: const Text('Adicionar ingrediente'),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    draft.name.clear();
                    draft.quantity.clear();
                    warning = null;
                    scanned = null;
                  }),
                  child: const Text('Ler outro código'),
                ),
                const Text(
                  'Dados de produtos: Open Food Facts (ODbL) • openfoodfacts.org',
                ),
              ],
            ),
    ),
  );
}
