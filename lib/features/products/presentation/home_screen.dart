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
import '../domain/low_stock.dart';
import '../domain/product_search.dart';
import 'min_stock_dialog.dart';

/// Valores especiales para la hoja de elegir lugar y para el filtro.
const _none = '__none__'; // "Sin lugar"
const _new = '__new__'; // "Nuevo lugar…"
const _low = '__low__'; // "Por reponer"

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

  /// Filtro activo: null = todos, [_none] = sin lugar, [_low] = por reponer,
  /// o el id de un lugar.
  String? _filter;

  /// Buscador de productos (se abre con la lupa de la barra superior).
  final _searchController = TextEditingController();
  bool _searching = false;
  String _query = '';

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_voice.stop());
    _controller.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _openSearch() => setState(() => _searching = true);

  void _closeSearch() {
    _searchController.clear();
    setState(() {
      _searching = false;
      _query = '';
    });
  }

  /// Campo de búsqueda que reemplaza al título en la barra superior.
  Widget _buildSearchField(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.appBarTheme.foregroundColor ??
        theme.colorScheme.onSurface;
    return TextField(
      controller: _searchController,
      autofocus: true,
      cursorColor: color,
      style: TextStyle(color: color, fontSize: 18),
      textInputAction: TextInputAction.search,
      onChanged: (v) => setState(() => _query = v),
      decoration: InputDecoration(
        hintText: 'Buscar producto',
        hintStyle: TextStyle(color: color.withValues(alpha: 0.7)),
        border: InputBorder.none,
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                icon: Icon(Icons.clear, color: color),
                tooltip: 'Borrar texto',
                onPressed: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
              ),
      ),
    );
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

  /// Hoja con las acciones de un producto: lugar, mínimo, renombrar, borrar.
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
              leading: const Icon(Icons.notifications_active_outlined),
              title: const Text('Stock mínimo'),
              subtitle: product.minStock == null
                  ? null
                  : Text('Actual: ${formatQuantity(product.minStock!)}'),
              onTap: () => Navigator.pop(ctx, 'min'),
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
      case 'min':
        await _setMinStock(product);
      case 'rename':
        await _renameProduct(product);
      case 'delete':
        await _deleteProduct(product);
    }
  }

  Future<void> _setMinStock(Product product) async {
    final repo = ref.read(inventoryRepositoryProvider);
    final result = await showDialog<MinStockResult>(
      context: context,
      builder: (_) => MinStockDialog(
        productName: product.name,
        initial: product.minStock,
      ),
    );
    if (result == null || !mounted) return;
    try {
      await repo.setMinStock(product.id, result.value);
      final value = result.value;
      _setFeedback(_Feedback(
        value == null
            ? 'Mínimo quitado: ${product.name}'
            : 'Mínimo de ${product.name}: ${formatQuantity(value)}',
      ));
    } on Exception catch (e) {
      _setFeedback(_Feedback(e.toString(), isError: true));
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
    if (filter == _low) return items.where(isLowStock).toList();
    if (filter == _none) {
      return items.where((p) => p.categoryId == null).toList();
    }
    return items.where((p) => p.categoryId == filter).toList();
  }

  /// Fila de chips. [lowCount] null = no hay productos con mínimo, sin chip.
  Widget _buildFilters(
      List<Category> categories,
      String? active,
      int? lowCount,
      ) {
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
          if (lowCount != null)
            chip('Por reponer ($lowCount)', active == _low,
                    () => setState(() => _filter = _low)),
          for (final c in categories)
            chip(c.name, active == c.id, () => setState(() => _filter = c.id)),
          if (categories.isNotEmpty)
            chip('Sin lugar', active == _none,
                    () => setState(() => _filter = _none)),
        ],
      ),
    );
  }

  /// Contenido de la lista según los datos y el filtro activo.
  Widget _buildProductList(
      BuildContext context,
      List<Product> all,
      String? active,
      Map<String, String> placeNames,
      ) {
    final scheme = Theme.of(context).colorScheme;

    if (all.isEmpty) {
      return const _EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'Inventario vacío',
        subtitle: 'Escribí o decí, por ejemplo:\n"Agregar 2 paquetes de fideos"',
      );
    }

    final byPlace = _applyFilter(all, active);
    final items =
        byPlace.where((p) => matchesQuery(p.name, _query)).toList();
    if (items.isEmpty && _query.trim().isNotEmpty) {
      return _EmptyState(
        icon: Icons.search_off,
        title: 'Sin resultados',
        subtitle: 'No hay productos que coincidan con "${_query.trim()}".',
      );
    }
    if (items.isEmpty) {
      return active == _low
          ? const _EmptyState(
        icon: Icons.check_circle_outline,
        title: 'Todo en orden',
        subtitle: 'No hay productos por reponer.',
      )
          : const _EmptyState(
        icon: Icons.inbox_outlined,
        title: 'Sin productos',
        subtitle: 'No hay productos en este lugar.',
      );
    }

    final countLabel =
    items.length == 1 ? '1 producto' : '${items.length} productos';

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              countLabel,
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 8),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final p = items[i];
              return _ProductCard(
                product: p,
                placeName: placeNames[p.categoryId],
                low: isLowStock(p),
                onTap: () => _showProductActions(p),
                onRemove: p.stock > 0
                    ? () => _quickMove(p, MovementType.remove)
                    : null,
                onAdd: () => _quickMove(p, MovementType.add),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFeedback(BuildContext context, _Feedback f) {
    final scheme = Theme.of(context).colorScheme;
    final textColor =
    f.isError ? scheme.onErrorContainer : scheme.onSecondaryContainer;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      padding: const EdgeInsets.only(left: 16, right: 4, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: f.isError ? scheme.errorContainer : scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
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

  Widget _buildInputBar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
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
                  filled: true,
                  fillColor: scheme.surfaceContainerHighest,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              onPressed: _toggleVoice,
              tooltip: _listening ? 'Detener' : 'Hablar',
              style: _listening
                  ? IconButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              )
                  : null,
              icon: Icon(_listening ? Icons.stop : Icons.mic),
            ),
            const SizedBox(width: 4),
            IconButton.filled(
              onPressed: _submit,
              tooltip: 'Enviar',
              icon: const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final allProducts = products.value ?? const <Product>[];
    final feedback = _feedback;

    final hasMin = allProducts.any((p) => p.minStock != null);
    final lowCount = allProducts.where(isLowStock).length;

    // Si el filtro elegido ya no corresponde, se vuelve a "Todos".
    final active = (_filter == null ||
        (_filter == _none && categories.isNotEmpty) ||
        (_filter == _low && hasMin) ||
        categories.any((c) => c.id == _filter))
        ? _filter
        : null;
    final placeNames = {for (final c in categories) c.id: c.name};

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? _buildSearchField(context)
            : const Text('StockVoice'),
        actions: _searching
            ? [
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Cerrar búsqueda',
                  onPressed: _closeSearch,
                ),
              ]
            : [
                IconButton(
                  icon: const Icon(Icons.search),
                  tooltip: 'Buscar',
                  onPressed: _openSearch,
                ),
                IconButton(
                  icon: const Icon(Icons.insights_outlined),
                  tooltip: 'Resumen',
                  onPressed: () => context.push('/dashboard'),
                ),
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
          if (categories.isNotEmpty || hasMin)
            _buildFilters(categories, active, hasMin ? lowCount : null),
          Expanded(
            child: products.when(
              data: (all) => _buildProductList(context, all, active, placeNames),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
          if (feedback != null) _buildFeedback(context, feedback),
          _buildInputBar(context),
        ],
      ),
    );
  }
}

/// Tarjeta de un producto: nombre, etiquetas y controles de stock.
class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.placeName,
    required this.low,
    required this.onTap,
    required this.onRemove,
    required this.onAdd,
  });
  final Product product;
  final String? placeName;
  final bool low;
  final VoidCallback onTap;
  final VoidCallback? onRemove;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: theme.textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (placeName != null || low) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (placeName != null)
                            _Tag(
                              icon: Icons.place_outlined,
                              text: placeName!,
                              background: scheme.secondaryContainer,
                              foreground: scheme.onSecondaryContainer,
                            ),
                          if (low)
                            _Tag(
                              icon: Icons.notifications_active_outlined,
                              text: 'Por reponer · mín. '
                                  '${formatQuantity(product.minStock!)}',
                              background: scheme.errorContainer,
                              foreground: scheme.onErrorContainer,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.remove),
                tooltip: 'Sacar 1',
                onPressed: onRemove,
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 44),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  formatQuantity(product.stock),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: low ? scheme.error : null,
                  ),
                ),
              ),
              IconButton.filledTonal(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.add),
                tooltip: 'Agregar 1',
                onPressed: onAdd,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Etiqueta chica con ícono (lugar, "Por reponer").
class _Tag extends StatelessWidget {
  const _Tag({
    required this.icon,
    required this.text,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pantalla vacía con ícono, título y explicación.
class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: scheme.outline),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
