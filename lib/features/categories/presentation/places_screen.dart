import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import 'place_name_dialog.dart';

class PlacesScreen extends ConsumerWidget {
  const PlacesScreen({super.key});

  void _say(ScaffoldMessengerState messenger, String text) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(categoriesRepositoryProvider);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const PlaceNameDialog(
        title: 'Nuevo lugar',
        confirmLabel: 'Crear',
      ),
    );
    if (name == null) return;
    try {
      final existing = await repo.findByName(name);
      if (existing != null) {
        _say(messenger, 'Ya existe el lugar "${existing.name}"');
        return;
      }
      await repo.createCategory(name);
    } on Exception catch (e) {
      _say(messenger, e.toString());
    }
  }

  Future<void> _rename(
      BuildContext context,
      WidgetRef ref,
      Category place,
      ) async {
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(categoriesRepositoryProvider);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => PlaceNameDialog(
        title: 'Renombrar lugar',
        confirmLabel: 'Guardar',
        initialName: place.name,
      ),
    );
    if (name == null) return;
    try {
      await repo.renameCategory(place.id, name);
    } on Exception catch (e) {
      _say(messenger, e.toString());
    }
  }

  Future<void> _delete(
      BuildContext context,
      WidgetRef ref,
      Category place,
      int productCount,
      ) async {
    final repo = ref.read(categoriesRepositoryProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Borrar "${place.name}"'),
        content: Text(
          productCount > 0
              ? 'Los productos de este lugar no se borran: '
              'quedan sin lugar.'
              : 'Se borra el lugar.',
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
    if (confirmed != true) return;
    await repo.deleteCategory(place.id);
  }

  String _countLabel(int n) {
    if (n == 0) return 'Sin productos';
    return n == 1 ? '1 producto' : '$n productos';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    final products = ref.watch(productsProvider).value ?? const <Product>[];
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final counts = <String, int>{};
    for (final p in products) {
      final id = p.categoryId;
      if (id != null) counts[id] = (counts[id] ?? 0) + 1;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Lugares')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _create(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo lugar'),
      ),
      body: categories.when(
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.place_outlined, size: 64, color: scheme.outline),
                    const SizedBox(height: 16),
                    Text('Todavía no hay lugares',
                        style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(
                      'Creá uno con el botón "Nuevo lugar": despensa, '
                      'cocina, baño…',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.builder(
            padding: EdgeInsets.only(
              bottom: 96 + MediaQuery.of(context).viewPadding.bottom,
            ),
            itemCount: items.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text(
                    'Tocá un lugar para renombrarlo',
                    style: theme.textTheme.labelLarge
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                );
              }
              final place = items[i - 1];
              final count = counts[place.id] ?? 0;
              return Card(
                margin:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _rename(context, ref, place),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: scheme.secondaryContainer,
                          foregroundColor: scheme.onSecondaryContainer,
                          child: const Icon(Icons.place_outlined),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                place.name,
                                style: theme.textTheme.titleMedium,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _countLabel(count),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Borrar',
                          onPressed: () => _delete(context, ref, place, count),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
