import 'dart:convert';

import '../../../core/database/app_database.dart';

class BackupFormatException implements Exception {
  BackupFormatException(this.message);
  final String message;

  @override
  String toString() => message;
}

class BackupSummary {
  const BackupSummary({
    required this.products,
    required this.movements,
    this.categories = 0,
  });
  final int products;
  final int movements;
  final int categories;
}

/// Exporta e importa todo el inventario como un archivo JSON.
///
/// Versiones del formato:
/// - 1: productos y movimientos.
/// - 2: agrega los lugares (categories). Los respaldos v1 se siguen leyendo.
class BackupRepository {
  BackupRepository(this._db);

  final AppDatabase _db;

  static const _appId = 'stockvoice';
  static const _formatVersion = 2;

  Future<String> exportJson() async {
    final categories = await _db.select(_db.categories).get();
    final products = await _db.select(_db.products).get();
    final movements = await _db.select(_db.movements).get();
    final data = {
      'app': _appId,
      'formatVersion': _formatVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'categories': categories.map((c) => c.toJson()).toList(),
      'products': products.map((p) => p.toJson()).toList(),
      'movements': movements.map((m) => m.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Reemplaza todos los datos actuales por los del respaldo.
  /// Valida todo antes de borrar nada.
  Future<BackupSummary> importJson(String source) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      throw BackupFormatException('El archivo no es un respaldo válido.');
    }
    if (decoded is! Map<String, dynamic> || decoded['app'] != _appId) {
      throw BackupFormatException('El archivo no es un respaldo de StockVoice.');
    }
    final version = decoded['formatVersion'];
    if (version is! int || version > _formatVersion) {
      throw BackupFormatException(
        'El respaldo es de una versión más nueva de la app.',
      );
    }

    final parsed = _parse(decoded);

    await _db.transaction(() async {
      await _db.delete(_db.movements).go();
      await _db.delete(_db.products).go();
      await _db.delete(_db.categories).go();
      await _db.batch((b) {
        b.insertAll(_db.categories, parsed.categories);
        b.insertAll(_db.products, parsed.products);
        b.insertAll(_db.movements, parsed.movements);
      });
    });

    return BackupSummary(
      products: parsed.products.length,
      movements: parsed.movements.length,
      categories: parsed.categories.length,
    );
  }

  ({
  List<Category> categories,
  List<Product> products,
  List<Movement> movements,
  }) _parse(Map<String, dynamic> data) {
    try {
      // Los respaldos v1 no traen 'categories': se toma como lista vacía.
      final rawCategories = (data['categories'] as List?) ?? const [];
      return (
      categories: rawCategories
          .map((e) => Category.fromJson(e as Map<String, dynamic>))
          .toList(),
      products: (data['products'] as List)
          .map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList(),
      movements: (data['movements'] as List)
          .map((e) => Movement.fromJson(e as Map<String, dynamic>))
          .toList(),
      );
    } catch (_) {
      throw BackupFormatException('El respaldo está dañado o incompleto.');
    }
  }
}