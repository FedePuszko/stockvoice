import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/format.dart';
import '../../categories/presentation/place_name_dialog.dart';
import '../../command/voice_input.dart';
import '../../movements/data/inventory_repository.dart';

/// Valores especiales para la hoja de elegir lugar y para el filtro.
const _none = '__none__'; // "Sin lugar"
const _new = '__new__'; // "Nuevo lugar…"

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
  final _voice = VoiceInput();
  _Feedback? _feedback;
  Timer? _timer;
  bool _listening = false;

  /// Filtro activo: null = todos, [_none] = sin lugar, o el id de un lugar.
  String? _filter;

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_voice.stop());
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
      final r = await ref.read(commandServiceProvider).run(
        text,
        source: _listening ? 'voice' : 'text',
      );
      _controller.clear();
      _setFeedback(_Feedback(
        r.productCreated
            ? 'Creado: ${r.productName} (${formatQuantity(r.stockAfter)})'
            : '${r.productName}: ${formatQuantity(r.stockAfter)}',
        undoMovementId: r.movementId,
      ));
    } on Exception catch (e) {
      _setFeedback(_Feedback(e.toString(), isError: true));
    }
  }

  /// Botones + y −: suma o resta 1 (o lo que quede, si hay menos de 1).
  Future<void> _quickMove(Product product, MovementType type) async {
    final quantity =
    (type == MovementType.remove && product.stock < 1) ? product.stock : 1.0;
    if (quantity <= 0) return;
    try {
      final r = await ref.read(inventoryRepositoryProvider).applyMovement(
        name: product.name,
        quantity: quantity,
        type: type,
      );
      _setFeedback(_Feedback(
        '${r.productName}: ${formatQuantity(r.stockAfter)}',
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
        'Deshecho. ${r.productName}: ${formatQuantity(r.stockAfter)}',
      ));
    } on Exception catch (e) {
      _setFeedback(_Feedback(e.toString(), isError: true));
    }
  }

  String _voiceError(String msg) {
    if (msg.contains('no_match') || msg.contains('speech_timeout')) {
      return 'No te escuché. Probá de nuevo.';
    }
    return 'Error de voz: $msg';
  }

  Future<void> _toggleVoice() async {
    if (_listening) {
      await _voice.stop();
      return;
    }
    FocusScope.of(context).unfocus();
    final ok = await _voice.start(
      onText: (text) {
        if (mounted) setState(() => _controller.text = text);
      },
      onFinal: (text) {
        if (!mounted || text.trim().isEmpty) return;
        _controller.text = text;
        _submit();
      },
      onStopped: () {
        if (mounted) setState(() => _listening = false);
      },
      onError: (msg) {
        if (!mounted) return;
        setState(() => _listening = false);
        _setFeedback(_Feedback(_voiceError(msg), isError: true));
      },
    );
    if (!mounted) return;
    if (ok) {
      setState(() => _listening = true);
    } else {
      _setFeedback(const _Feedback(
        'No se pudo activar el micrófono. Revisá el permiso de la app.',
        isError: true,
      ));
    }
  }

  /// Hoja con las acciones de un producto: lugar, renombrar, borrar.
  Future<void> _showProductActions(Product product) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                '${product.name} · ${formatQuantity(product.stock)}',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.place_outlined),
              title: const Text('Cambiar lugar'),
              onTap: () => Navigator.pop(ctx, 'place'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Renombrar'),
              onTap: () => Navigator.pop(ctx, 'rename'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Borrar producto'),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;

    switch (action) {
      case 'place':
        await _pickPlace(product);
      case 'rename':
        await _renameProduct(product);
      case 'delete':
        await _deleteProduct(product);
    }
  }

  Future<void> _renameProduct(Product product) async {
    final repo = ref.read(inventoryRepositoryProvider);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => PlaceNameDialog(
        title: 'Renombrar producto',
        confirmLabel: 'Guardar',
        initialName: product.name,
        hintText: 'Ej: Fideos',
      ),
    );
    if (name == null || !mounted) return;
    try {
      await repo.renameProduct(product.id, name);
    } on Exception catch (e) {
      _setFeedback(_Feedback(e.toString(), isError: true));
    }
  }

  Future<void> _deleteProduct(Product product) async {
    final repo = ref.read(inventoryRepositoryProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Borrar "${product.name}"'),
        content: Text(
          product.stock > 0
              ? 'Tiene ${formatQuantity(product.stock)} en stock. '
              'Se oculta de la lista y su historial se conserva.'
              : 'Se oculta de la lista y su historial se conserva.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await repo.deleteProduct(product.id);
      _setFeedback(_Feedback('Borrado: ${product.name}'));
    } on Exception catch (e) {
      _setFeedback(_Feedback(e.toString(), isError: true));
    }
  }

  /// Hoja para elegir (o crear) el lugar de un producto.
  Future<void> _pickPlace(Product product) async {
    final repo = ref.read(categoriesRepositoryProvider);
    final categories = ref.read(categoriesProvider).value ?? const <Category>[];

    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Lugar de ${product.name}',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
            for (final c in categories)
              ListTile(
                leading: Icon(
                  c.id == product.categoryId
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                ),
                title: Text(c.name),
                onTap: () => Navigator.pop(ctx, c.id),
              ),
            ListTile(
              leading: Icon(
                product.categoryId == null
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
              ),
              title: const Text('Sin lugar'),
              onTap: () => Navigator.pop(ctx, _none),
            ),
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('Nuevo lugar…'),
              onTap: () => Navigator.pop(ctx, _new),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;

    String? targetId;
    if (choice == _new) {
      final name = await showDialog<String>(
        context: context,
        builder: (_) => const PlaceNameDialog(
          title: 'Nuevo lugar',
          confirmLabel: 'Crear',
        ),
      );
      if (name == null || !mounted) return;
      final place = await repo.createCategory(name);
      targetId = place.id;
    } else if (choice == _none) {
      targetId = null;
    } else {
      targetId = choice;
    }

    await repo.setProductCategory(product.id, targetId);
  }

  List<Product> _applyFilter(List<Product> items, String? filter) {
    if (filter == null) return items;
    if (filter == _none) {
      return items.where((p) => p.categoryId == null).toList();
    }
    return items.where((p) => p.categoryId == filter).toList();
  }

  Widget _buildFilters(List<Category> categories, String? active) {
    Widget chip(String label, bool selected, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );

    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          chip('Todos', active == null, () => setState(() => _filter = null)),
          for (final c in categories)
            chip(c.name, active == c.id, () => setState(() => _filter = c.id)),
          chip('Sin lugar', active == _none,
                  () => setState(() => _filter = _none)),
        ],
      ),
    );
  }

  /// Los botones − [stock] + de cada fila.
  Widget _buildStockControls(BuildContext context, Product p) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.remove_circle_outline),
          tooltip: 'Sacar 1',
          onPressed:
          p.stock > 0 ? () => _quickMove(p, MovementType.remove) : null,
        ),
        Container(
          constraints: const BoxConstraints(minWidth: 32),
          alignment: Alignment.center,
          child: Text(
            formatQuantity(p.stock),
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.add_circle_outline),
          tooltip: 'Agregar 1',
          onPressed: () => _quickMove(p, MovementType.add),
        ),
      ],
    );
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
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final feedback = _feedback;

    // Si el lugar filtrado ya no existe, se vuelve a "Todos".
    final active = (_filter == null ||
        _filter == _none ||
        categories.any((c) => c.id == _filter))
        ? _filter
        : null;
    final placeNames = {for (final c in categories) c.id: c.name};

    return Scaffold(
      appBar: AppBar(
        title: const Text('StockVoice'),
        actions: [
          IconButton(
            icon: const Icon(Icons.place_outlined),
            tooltip: 'Lugares',
            onPressed: () => context.push('/places'),
          ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Historial',
            onPressed: () => context.push('/history'),
          ),
          IconButton(
            icon: const Icon(Icons.backup_outlined),
            tooltip: 'Respaldo',
            onPressed: () => context.push('/backup'),
          ),
        ],
      ),
      body: Column(
        children: [
          if (categories.isNotEmpty) _buildFilters(categories, active),
          Expanded(
            child: products.when(
              data: (all) {
                if (all.isEmpty) {
                  return const Center(
                    child: Text(
                      'Inventario vacío.\nProbá: "Agregar 2 paquetes de fideos"',
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                final items = _applyFilter(all, active);
                if (items.isEmpty) {
                  return const Center(
                    child: Text('No hay productos en este lugar.'),
                  );
                }
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final p = items[i];
                    final place = placeNames[p.categoryId];
                    return ListTile(
                      title: Text(p.name),
                      subtitle: place == null ? null : Text(place),
                      onTap: () => _showProductActions(p),
                      trailing: _buildStockControls(context, p),
                    );
                  },
                );
              },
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
                      decoration: InputDecoration(
                        hintText: _listening
                            ? 'Escuchando…'
                            : 'Ej: agregar 2 paquetes de fideos',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: _toggleVoice,
                    tooltip: _listening ? 'Detener' : 'Hablar',
                    icon: Icon(_listening ? Icons.stop : Icons.mic),
                  ),
                  const SizedBox(width: 4),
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