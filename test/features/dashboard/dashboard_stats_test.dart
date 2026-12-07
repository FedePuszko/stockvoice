import 'package:flutter_test/flutter_test.dart';
import 'package:stockvoice/core/database/app_database.dart';
import 'package:stockvoice/features/dashboard/domain/dashboard_stats.dart';

final _now = DateTime(2026, 12, 7);

Product _product(
  String id, {
  double stock = 1,
  double? minStock,
  String? categoryId,
}) =>
    Product(
      id: id,
      name: 'Producto $id',
      nameNormalized: 'producto $id',
      stock: stock,
      minStock: minStock,
      categoryId: categoryId,
      createdAt: _now,
      updatedAt: _now,
    );

Category _place(String id, String name) => Category(
      id: id,
      name: name,
      nameNormalized: name.toLowerCase(),
      createdAt: _now,
    );

Movement _movement(String type, double quantity) => Movement(
      id: '$type$quantity',
      productId: 'p1',
      type: type,
      quantity: quantity,
      stockAfter: 0,
      source: 'manual',
      createdAt: _now,
    );

void main() {
  test('sin datos todo es cero', () {
    final s = computeDashboardStats(
      products: const [],
      categories: const [],
      movements: const [],
    );
    expect(s.totalProducts, 0);
    expect(s.lowStock, 0);
    expect(s.outOfStock, 0);
    expect(s.movements, 0);
    expect(s.places, isEmpty);
  });

  test('cuenta productos, por reponer y sin stock', () {
    final s = computeDashboardStats(
      products: [
        _product('a', stock: 5, minStock: 2), // en orden
        _product('b', stock: 2, minStock: 2), // por reponer (llegó al mínimo)
        _product('c', stock: 0), // sin stock, sin mínimo
        _product('d', stock: 0, minStock: 1), // sin stock y por reponer
      ],
      categories: const [],
      movements: const [],
    );
    expect(s.totalProducts, 4);
    expect(s.lowStock, 2);
    expect(s.outOfStock, 2);
  });

  test('agrupa por lugar y agrega "Sin lugar" al final', () {
    final s = computeDashboardStats(
      products: [
        _product('a', categoryId: 'l1'),
        _product('b', categoryId: 'l1', stock: 1, minStock: 3),
        _product('c', categoryId: 'l2'),
        _product('d'),
        _product('e', categoryId: 'borrado'),
      ],
      categories: [_place('l1', 'Despensa'), _place('l2', 'Cocina')],
      movements: const [],
    );
    expect(s.places.map((p) => p.name),
        ['Despensa', 'Cocina', 'Sin lugar']);
    expect(s.places[0].products, 2);
    expect(s.places[0].lowStock, 1);
    expect(s.places[1].products, 1);
    expect(s.places[2].products, 2); // sin lugar + lugar que ya no existe
    expect(s.places[2].placeId, isNull);
  });

  test('un lugar sin productos aparece con cero', () {
    final s = computeDashboardStats(
      products: const [],
      categories: [_place('l1', 'Baño')],
      movements: const [],
    );
    expect(s.places.single.name, 'Baño');
    expect(s.places.single.products, 0);
  });

  test('clasifica movimientos en entradas y salidas', () {
    final s = computeDashboardStats(
      products: const [],
      categories: const [],
      movements: [
        _movement('ADD', 2),
        _movement('CREATE', 1),
        _movement('REMOVE', 1),
        _movement('ADJUST', 3), // ajuste positivo: entrada
        _movement('ADJUST', -1), // ajuste negativo: salida
      ],
    );
    expect(s.entries, 3);
    expect(s.exits, 2);
    expect(s.movements, 5);
  });
}
