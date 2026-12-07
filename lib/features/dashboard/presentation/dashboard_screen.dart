import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/database/app_database.dart';
import '../domain/dashboard_stats.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  /// Período del resumen de movimientos: 7, 30 o 90 días.
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    final categories = ref.watch(categoriesProvider);
    final movements = ref.watch(periodMovementsProvider(_days));

    final loading = products.isLoading ||
        categories.isLoading ||
        (movements.isLoading && !movements.hasValue);

    Widget body;
    if (products.hasError || categories.hasError || movements.hasError) {
      body = const Center(child: Text('No se pudo cargar el resumen.'));
    } else if (loading) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final stats = computeDashboardStats(
        products: products.value ?? const <Product>[],
        categories: categories.value ?? const <Category>[],
        movements: [for (final e in movements.value ?? []) e.movement],
      );
      body = _buildContent(context, stats);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Resumen')),
      body: body,
    );
  }

  Widget _buildContent(BuildContext context, DashboardStats stats) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (stats.totalProducts == 0 && stats.movements == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.insights_outlined, size: 64, color: scheme.outline),
              const SizedBox(height: 16),
              Text('Todavía no hay datos', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                'Cuando cargues productos y movimientos, el resumen '
                'aparece acá.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }

    final maxProducts = stats.places.fold<int>(
      1,
      (m, p) => p.products > m ? p.products : m,
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(
        8,
        8,
        8,
        24 + MediaQuery.of(context).viewPadding.bottom,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 7, label: Text('7 días')),
              ButtonSegment(value: 30, label: Text('30 días')),
              ButtonSegment(value: 90, label: Text('90 días')),
            ],
            selected: {_days},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _days = s.first),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.inventory_2_outlined,
                value: '${stats.totalProducts}',
                label: 'Productos',
              ),
            ),
            Expanded(
              child: _StatTile(
                icon: Icons.notifications_active_outlined,
                value: '${stats.lowStock}',
                label: 'Por reponer',
                alert: stats.lowStock > 0,
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.remove_shopping_cart_outlined,
                value: '${stats.outOfStock}',
                label: 'Sin stock',
                alert: stats.outOfStock > 0,
              ),
            ),
            Expanded(
              child: _StatTile(
                icon: Icons.swap_vert,
                value: '${stats.movements}',
                label: 'Movimientos en $_days días',
                detail: '${stats.entries} entradas · ${stats.exits} salidas',
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 20, 12, 4),
          child: Text(
            'Stock por lugar',
            style: theme.textTheme.titleMedium,
          ),
        ),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: stats.places.isEmpty
                ? Text(
                    'Todavía no hay lugares. Creá uno desde la pantalla '
                    'Lugares.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < stats.places.length; i++) ...[
                        if (i > 0) const SizedBox(height: 16),
                        _PlaceRow(
                          place: stats.places[i],
                          maxProducts: maxProducts,
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

/// Número grande con ícono y etiqueta.
class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    this.detail,
    this.alert = false,
  });

  final IconData icon;
  final String value;
  final String label;
  final String? detail;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final background = alert ? scheme.errorContainer : null;
    final foreground =
        alert ? scheme.onErrorContainer : scheme.onSurfaceVariant;
    final valueColor = alert ? scheme.onErrorContainer : scheme.primary;

    return Card(
      color: background,
      margin: const EdgeInsets.all(4),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: foreground),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(color: foreground),
            ),
            if (detail != null) ...[
              const SizedBox(height: 4),
              Text(
                detail!,
                style: theme.textTheme.bodySmall?.copyWith(color: foreground),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Fila de un lugar: nombre, cantidad de productos y barra proporcional.
class _PlaceRow extends StatelessWidget {
  const _PlaceRow({required this.place, required this.maxProducts});

  final PlaceStats place;
  final int maxProducts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final count = place.products == 1 ? '1 producto' : '${place.products} productos';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                place.name,
                style: theme.textTheme.bodyLarge,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              count,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: place.products / maxProducts,
            minHeight: 8,
          ),
        ),
        if (place.lowStock > 0) ...[
          const SizedBox(height: 4),
          Text(
            '${place.lowStock} por reponer',
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
          ),
        ],
      ],
    );
  }
}
