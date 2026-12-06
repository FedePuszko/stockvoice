import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/normalize_name.dart';

class CategoryAlreadyExistsException implements Exception {
  @override
  String toString() => 'Ya existe un lugar con ese nombre';
}

class CategoriesRepository {
  CategoriesRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  /// Lista de lugares ordenados por nombre, que se actualiza sola.
  Stream<List<Category>> watchCategories() {
    return (_db.select(_db.categories)
      ..orderBy([(c) => OrderingTerm.asc(c.name)]))
        .watch();
  }

  /// Busca un lugar por nombre, sin importar mayúsculas ni tildes.
  /// Devuelve null si no existe.
  Future<Category?> findByName(String name) {
    final key = normalizeName(name.trim());
    return (_db.select(_db.categories)
      ..where((c) => c.nameNormalized.equals(key)))
        .getSingleOrNull();
  }

  /// Crea un lugar. Si ya existe uno con ese nombre (sin importar
  /// mayúsculas ni tildes), devuelve el existente.
  Future<Category> createCategory(String name) {
    final clean = name.trim();
    if (clean.isEmpty) {
      throw ArgumentError.value(name, 'name', 'no puede estar vacío');
    }

    return _db.transaction(() async {
      final key = normalizeName(clean);

      final existing = await (_db.select(_db.categories)
        ..where((c) => c.nameNormalized.equals(key)))
          .getSingleOrNull();
      if (existing != null) return existing;

      final id = _uuid.v4();
      await _db.into(_db.categories).insert(CategoriesCompanion.insert(
        id: id,
        name: clean,
        nameNormalized: key,
        createdAt: DateTime.now(),
      ));

      return (_db.select(_db.categories)..where((c) => c.id.equals(id)))
          .getSingle();
    });
  }

  /// Cambia el nombre de un lugar. Si ya existe OTRO lugar con ese nombre
  /// (sin importar mayúsculas ni tildes), lanza [CategoryAlreadyExistsException].
  Future<void> renameCategory(String categoryId, String name) {
    final clean = name.trim();
    if (clean.isEmpty) {
      throw ArgumentError.value(name, 'name', 'no puede estar vacío');
    }

    return _db.transaction(() async {
      final key = normalizeName(clean);

      final clash = await (_db.select(_db.categories)
        ..where((c) =>
        c.nameNormalized.equals(key) & c.id.equals(categoryId).not()))
          .getSingleOrNull();
      if (clash != null) throw CategoryAlreadyExistsException();

      await (_db.update(_db.categories)
        ..where((c) => c.id.equals(categoryId)))
          .write(CategoriesCompanion(
        name: Value(clean),
        nameNormalized: Value(key),
      ));
    });
  }

  /// Asigna un lugar a un producto. Con [categoryId] null lo deja sin lugar.
  Future<void> setProductCategory(String productId, String? categoryId) async {
    await (_db.update(_db.products)..where((p) => p.id.equals(productId)))
        .write(ProductsCompanion(
      categoryId: Value(categoryId),
      updatedAt: Value(DateTime.now()),
    ));
  }

  /// Borra un lugar. Sus productos NO se borran: quedan sin lugar.
  Future<void> deleteCategory(String categoryId) {
    return _db.transaction(() async {
      await (_db.update(_db.products)
        ..where((p) => p.categoryId.equals(categoryId)))
          .write(const ProductsCompanion(categoryId: Value(null)));

      await (_db.delete(_db.categories)
        ..where((c) => c.id.equals(categoryId)))
          .go();
    });
  }
}