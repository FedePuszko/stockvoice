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
        data: (items) {
          if (items.isEmpty) return const _EmptyHistory();

          // Encabezados por día: una fecha (DateTime) y luego sus movimientos.
          final rows = <Object>[];
          DateTime? lastDay;
          for (final e in items) {
            final d = e.movement.createdAt.toLocal();
            final day = DateTime(d.year, d.month, d.day);
            if (day != lastDay) {
              rows.add(day);
              lastDay = day;
            }
            rows.add(e);
          }

          return ListView.builder(
            padding: EdgeInsets.only(
              bottom: 16 + MediaQuery.of(context).viewPadding.bottom,
            ),
            itemCount: rows.length,
            itemBuilder: (context, i) {
              final row = rows[i];
              if (row is DateTime) return _DayHeader(day: row);
              return _MovementTile(entry: row as MovementEntry);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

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
            Icon(Icons.history, size: 64, color: scheme.outline),
            const SizedBox(height: 16),
            Text('Todavía no hay movimientos',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Cada vez que agregues o saques algo, va a aparecer acá.',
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

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day});

  final DateTime day;

  String _label() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Hoy';
    if (diff == 1) return 'Ayer';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(day.day)}/${two(day.month)}/${day.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        _label(),
        style: theme.textTheme.labelLarge
            ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }
}

class _MovementTile extends StatelessWidget {
  const _MovementTile({required this.entry});

  final MovementEntry entry;

  String _time(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final l = d.toLocal();
    return '${two(l.hour)}:${two(l.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final m = entry.movement;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final negative =
        m.type == 'REMOVE' || (m.type == 'ADJUST' && m.quantity < 0);
    final sign = negative ? '-' : '+';
    final raw = m.rawText;
    final hasRaw = raw != null && raw.isNotEmpty;

    final background =
        negative ? scheme.errorContainer : scheme.primaryContainer;
    final foreground =
        negative ? scheme.onErrorContainer : scheme.onPrimaryContainer;
    final color = negative ? scheme.error : scheme.primary;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: background,
              foregroundColor: foreground,
              child: Icon(_icon(m.type)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.productName,
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_label(m.type)} · ${_time(m.createdAt)}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  if (hasRaw) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '"$raw"',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$sign${formatQuantity(m.quantity.abs())}',
              style: theme.textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _icon(String type) => switch (type) {
      'CREATE' => Icons.fiber_new_outlined,
      'ADD' => Icons.add,
      'REMOVE' => Icons.remove,
      'ADJUST' => Icons.tune,
      _ => Icons.swap_vert,
    };

String _label(String type) => switch (type) {
      'CREATE' => 'Alta',
      'ADD' => 'Entrada',
      'REMOVE' => 'Salida',
      'ADJUST' => 'Ajuste',
      _ => type,
    };
