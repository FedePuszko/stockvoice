import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/providers.dart';
import 'features/movements/data/inventory_repository.dart';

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

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showMessage(ScaffoldMessengerState messenger, String text) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(inventoryRepositoryProvider);
    try {
      final r = await ref.read(commandServiceProvider).run(text);
      _controller.clear();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          duration: const Duration(seconds: 6),
          content: Text(r.productCreated
              ? 'Creado: ${r.productName} (${_fmt(r.stockAfter)})'
              : '${r.productName}: ${_fmt(r.stockAfter)}'),
          action: SnackBarAction(
            label: 'Deshacer',
            onPressed: () => _undo(messenger, repo, r.movementId),
          ),
        ));
    } on Exception catch (e) {
      _showMessage(messenger, e.toString());
    }
  }

  Future<void> _undo(
      ScaffoldMessengerState messenger,
      InventoryRepository repo,
      String movementId,
      ) async {
    try {
      final r = await repo.undoMovement(movementId);
      _showMessage(
          messenger, 'Deshecho. ${r.productName}: ${_fmt(r.stockAfter)}');
    } on Exception catch (e) {
      _showMessage(messenger, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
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