import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/normalize_name.dart';

enum MovementType {
  add('ADD'),
  remove('REMOVE'),
  adjust('ADJUST'),
  create('CREATE');

  const MovementType(this.code);
  final String code;
}

class ProductNotFoundException implements Exception {
  ProductNotFoundException(this.name);
  final String name;
  @override
  String toString() => 'No existe el producto "$name"';
}

class InsufficientStockException implements Exception {
  InsufficientStockException(this.productName, this.available, this.requested);
  final String productName;
  final double available;
  final double requested;
  @override
  String toString() =>
      'Stock insuficiente de $productName: hay $available, pediste $requested';
}

class MovementResult {
  MovementResult({
    required this.movementId,
    required this.productName,
    required this.stockAfter,
    required this.productCreated,
  });
  final String movementId;
  final String productName;
  final double stockAfter;
  final bool productCreated;
}

class InventoryRepository {
  InventoryRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  /// Lista de productos activos, ordenados por nombre, que se actualiza sola.
  Stream<List<Product>> watchProducts() {
    return (_db.select(_db.products)
      ..where((p) => p.deletedAt.isNull())
      ..orderBy([(p) => OrderingTerm.asc(p.name)]))
        .watch();
  }

  /// Suma ([MovementType.add]) o resta ([MovementType.remove]) stock.
  /// Si el producto no existe y se agrega, lo crea. Todo en una transacción.
  Future<MovementResult> applyMovement({
    required String name,
    required double quantity,
    required MovementType type,
    String source = 'manual',
    String? rawText,
  }) {
    if (quantity <= 0) {
      throw ArgumentError.value(quantity, 'quantity', 'debe ser mayor a 0');
    }
    if (type != MovementType.add && type != MovementType.remove) {
      throw ArgumentError.value(type, 'type', 'solo add o remove');
    }

    return _db.transaction(() async {
      final key = normalizeName(name);
      final now = DateTime.now();

      Product? product = await (_db.select(_db.products)
        ..where((p) => p.nameNormalized.equals(key)))
          .getSingleOrNull();

      var created = false;
      final isDeleted = product?.deletedAt != null;

      if (product == null || isDeleted) {
        if (type == MovementType.remove) throw ProductNotFoundException(name);
        created = true;
        if (product == null) {
          await _db.into(_db.products).insert(ProductsCompanion.insert(
            id: _uuid.v4(),
            name: name.trim(),
            nameNormalized: key,
            createdAt: now,
            updatedAt: now,
          ));
        } else {
          // Reactivar un producto borrado, empezando de cero.
          await (_db.update(_db.products)
            ..where((p) => p.id.equals(product!.id)))
              .write(ProductsCompanion(
            deletedAt: const Value(null),
            stock: const Value(0),
            updatedAt: Value(now),
          ));
        }
        product = await (_db.select(_db.products)
          ..where((p) => p.nameNormalized.equals(key)))
            .getSingle();
      }

      final delta = type == MovementType.remove ? -quantity : quantity;
      final newStock = product.stock + delta;
      if (newStock < 0) {
        throw InsufficientStockException(product.name, product.stock, quantity);
      }

      await (_db.update(_db.products)..where((p) => p.id.equals(product!.id)))
          .write(ProductsCompanion(
        stock: Value(newStock),
        updatedAt: Value(now),
      ));

      final movementId = _uuid.v4();
      await _db.into(_db.movements).insert(MovementsCompanion.insert(
        id: movementId,
        productId: product.id,
        type: (created ? MovementType.create : type).code,
        quantity: quantity,
        stockAfter: newStock,
        source: source,
        createdAt: now,
        rawText: Value(rawText),
      ));

      return MovementResult(
        movementId: movementId,
        productName: product.name,
        stockAfter: newStock,
        productCreated: created,
      );
    });
  }

  /// Revierte un movimiento agregando uno de corrección (tipo ADJUST, con
  /// cantidad con signo). Si deshace la creación de un producto, lo oculta.
  Future<MovementResult> undoMovement(String movementId) {
    return _db.transaction(() async {
      final mov = await (_db.select(_db.movements)
        ..where((m) => m.id.equals(movementId)))
          .getSingle();
      final product = await (_db.select(_db.products)
        ..where((p) => p.id.equals(mov.productId)))
          .getSingle();

      final delta =
      mov.type == MovementType.remove.code ? mov.quantity : -mov.quantity;
      final newStock = product.stock + delta;
      if (newStock < 0) {
        throw InsufficientStockException(
            product.name, product.stock, mov.quantity);
      }

      final now = DateTime.now();
      final hide = mov.type == MovementType.create.code && newStock == 0;

      await (_db.update(_db.products)..where((p) => p.id.equals(product.id)))
          .write(ProductsCompanion(
        stock: Value(newStock),
        updatedAt: Value(now),
        deletedAt: hide ? Value(now) : const Value.absent(),
      ));

      final undoId = _uuid.v4();
      await _db.into(_db.movements).insert(MovementsCompanion.insert(
        id: undoId,
        productId: product.id,
        type: MovementType.adjust.code,
        quantity: delta,
        stockAfter: newStock,
        source: 'undo',
        createdAt: now,
        rawText: Value(mov.rawText == null
            ? 'Deshacer'
            : 'Deshacer: ${mov.rawText}'),
      ));

      return MovementResult(
        movementId: undoId,
        productName: product.name,
        stockAfter: newStock,
        productCreated: false,
      );
    });
  }
}