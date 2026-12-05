import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/providers.dart';

void main() {
  runApp(const ProviderScope(child: StockVoiceApp()));
}

class StockVoiceApp extends StatelessWidget {
  const StockVoiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StockVoice',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const HomeScreen(),
    );
  }
}

String _fmt(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toString();

/// Mensaje de la última acción, que se muestra sobre la barra de texto.
class _Feedback {
  const _Feedback(this.text, {this.undoMovementId, this.isError = false});

  final String text;
  final String? undoMovementId;
  final bool isError;
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _controller = TextEditingController();
  _Feedback? _feedback;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _setFeedback(_Feedback? feedback) {
    _timer?.cancel();
    if (!mounted) return;
    setState(() => _feedback = feedback);
    if (feedback != null) {
      _timer = Timer(const Duration(seconds: 6), () {
        if (mounted) setState(() => _feedback = null);
      });
    }
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    try {
      final r = await ref.read(commandServiceProvider).run(text);
      _controller.clear();
      _setFeedback(_Feedback(
        r.productCreated
            ? 'Creado: ${r.productName} (${_fmt(r.stockAfter)})'
            : '${r.productName}: ${_fmt(r.stockAfter)}',
        undoMovementId: r.movementId,
      ));
    } on Exception catch (e) {
      _setFeedback(_Feedback(e.toString(), isError: true));
    }
  }

  Future<void> _undo(String movementId) async {
    final repo = ref.read(inventoryRepositoryProvider);
    try {
      final r = await repo.undoMovement(movementId);
      _setFeedback(_Feedback(
        'Deshecho. ${r.productName}: ${_fmt(r.stockAfter)}',
      ));
    } on Exception catch (e) {
      _setFeedback(_Feedback(e.toString(), isError: true));
    }
  }

  Widget _buildFeedback(BuildContext context, _Feedback f) {
    final scheme = Theme.of(context).colorScheme;
    final textColor =
    f.isError ? scheme.onErrorContainer : scheme.onSecondaryContainer;
    return Container(
      width: double.infinity,
      color: f.isError ? scheme.errorContainer : scheme.secondaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(f.text, style: TextStyle(color: textColor))),
          if (f.undoMovementId != null)
            TextButton(
              onPressed: () => _undo(f.undoMovementId!),
              child: const Text('Deshacer'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    final feedback = _feedback;
    return Scaffold(
      appBar: AppBar(title: const Text('StockVoice')),
      body: Column(
        children: [
          Expanded(
            child: products.when(
              data: (items) => items.isEmpty
                  ? const Center(
                child: Text(
                  'Inventario vacío.\nProbá: "Agregar 2 paquetes de fideos"',
                  textAlign: TextAlign.center,
                ),
              )
                  : ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final p = items[i];
                  return ListTile(
                    title: Text(p.name),
                    trailing: Text(
                      _fmt(p.stock),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  );
                },
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
          if (feedback != null) _buildFeedback(context, feedback),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _submit(),
                      decoration: const InputDecoration(
                        hintText: 'Ej: agregar 2 paquetes de fideos',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _submit,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}