import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';

/// Un movimiento junto con el nombre de su producto.
class MovementEntry {
  const MovementEntry(this.movement, this.productName);

  final Movement movement;
  final String productName;
}

/// Solo lectura: consulta el historial de movimientos.
class HistoryRepository {
  HistoryRepository(this._db);

  final AppDatabase _db;

  /// Movimientos del más reciente al más antiguo, actualizados en vivo.
  Stream<List<MovementEntry>> watchMovements({int limit = 200}) {
    final query = _db.select(_db.movements).join([
      innerJoin(
        _db.products,
        _db.products.id.equalsExp(_db.movements.productId),
      ),
    ])
      ..orderBy([
        OrderingTerm.desc(_db.movements.createdAt),
        OrderingTerm.desc(_db.movements.rowId),
      ])
      ..limit(limit);

    return query.watch().map(
          (rows) => rows
          .map((row) => MovementEntry(
        row.readTable(_db.movements),
        row.readTable(_db.products).name,
      ))
          .toList(),
    );
  }
}