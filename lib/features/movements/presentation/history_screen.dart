import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/utils/format.dart';
import '../data/history_repository.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movements = ref.watch(movementsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Historial')),
      body: movements.when(
        data: (items) => items.isEmpty
            ? const Center(child: Text('Todavía no hay movimientos.'))
            : ListView.separated(
          itemCount: items.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, i) => _MovementTile(entry: items[i]),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _MovementTile extends StatelessWidget {
  const _MovementTile({required this.entry});

  final MovementEntry entry;

  @override
  Widget build(BuildContext context) {
    final m = entry.movement;
    final scheme = Theme.of(context).colorScheme;
    final negative =
        m.type == 'REMOVE' || (m.type == 'ADJUST' && m.quantity < 0);
    final color = negative ? scheme.error : scheme.primary;
    final sign = negative ? '-' : '+';
    final raw = m.rawText;
    final hasRaw = raw != null && raw.isNotEmpty;

    return ListTile(
      title: Text(entry.productName),
      subtitle: Text([
        '${formatDateTime(m.createdAt)} · ${_label(m.type)}',
        if (hasRaw) '"$raw"',
      ].join('\n')),
      isThreeLine: hasRaw,
      trailing: Text(
        '$sign${formatQuantity(m.quantity.abs())}',
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(color: color),
      ),
    );
  }
}

String _label(String type) => switch (type) {
  'CREATE' => 'Alta',
  'ADD' => 'Entrada',
  'REMOVE' => 'Salida',
  'ADJUST' => 'Ajuste',
  _ => type,
};