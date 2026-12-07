import '../../../core/database/app_database.dart';
import '../../products/domain/low_stock.dart';

/// Resumen de un lugar: cuántos productos tiene y cuántos hay que reponer.
class PlaceStats {
  const PlaceStats({
    required this.placeId,
    required this.name,
    required this.products,
    required this.lowStock,
  });

  /// Null = productos sin lugar.
  final String? placeId;
  final String name;
  final int products;
  final int lowStock;
}

/// Números que muestra el dashboard.
class DashboardStats {
  const DashboardStats({
    required this.totalProducts,
    required this.lowStock,
    required this.outOfStock,
    required this.entries,
    required this.exits,
    required this.places,
  });

  final int totalProducts;
  final int lowStock;
  final int outOfStock;

  /// Cantidad de movimientos de entrada y de salida en el período.
  final int entries;
  final int exits;

  final List<PlaceStats> places;

  int get movements => entries + exits;
}

/// Un movimiento suma stock si es alta, entrada o ajuste positivo.
bool _isEntry(Movement m) =>
    m.type == 'ADD' ||
    m.type == 'CREATE' ||
    (m.type == 'ADJUST' && m.quantity > 0);

bool _isExit(Movement m) =>
    m.type == 'REMOVE' || (m.type == 'ADJUST' && m.quantity < 0);

/// Calcula el resumen a partir de los productos actuales, los lugares y los
/// movimientos del período que se quiere ver.
DashboardStats computeDashboardStats({
  required List<Product> products,
  required List<Category> categories,
  required List<Movement> movements,
}) {
  final places = <PlaceStats>[];
  final knownIds = <String>{};

  for (final c in categories) {
    knownIds.add(c.id);
    final inPlace = products.where((p) => p.categoryId == c.id).toList();
    places.add(PlaceStats(
      placeId: c.id,
      name: c.name,
      products: inPlace.length,
      lowStock: inPlace.where(isLowStock).length,
    ));
  }

  // Productos sin lugar (o cuyo lugar ya no existe).
  final unplaced = products
      .where((p) => p.categoryId == null || !knownIds.contains(p.categoryId))
      .toList();
  if (unplaced.isNotEmpty) {
    places.add(PlaceStats(
      placeId: null,
      name: 'Sin lugar',
      products: unplaced.length,
      lowStock: unplaced.where(isLowStock).length,
    ));
  }

  return DashboardStats(
    totalProducts: products.length,
    lowStock: products.where(isLowStock).length,
    outOfStock: products.where((p) => p.stock <= 0).length,
    entries: movements.where(_isEntry).length,
    exits: movements.where(_isExit).length,
    places: places,
  );
}
