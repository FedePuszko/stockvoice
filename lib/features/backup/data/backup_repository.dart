import 'dart:convert';

import '../../../core/database/app_database.dart';

class BackupFormatException implements Exception {
  BackupFormatException(this.message);
  final String message;

  @override
  String toString() => message;
}

class BackupSummary {
  const BackupSummary({required this.products, required this.movements});
  final int products;
  final int movements;
}

/// Exporta e importa todo el inventario como un archivo JSON.
class BackupRepository {
  BackupRepository(this._db);

  final AppDatabase _db;

  static const _appId = 'stockvoice';
  static const _formatVersion = 1;

  Future<String> exportJson() async {
    final products = await _db.select(_db.products).get();
    final movements = await _db.select(_db.movements).get();
    final data = {
      'app': _appId,
      'formatVersion': _formatVersion,
      'exportedAt': DateTime.now().toIso8601String(),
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
      await _db.batch((b) {
        b.insertAll(_db.products, parsed.products);
        b.insertAll(_db.movements, parsed.movements);
      });
    });

    return BackupSummary(
      products: parsed.products.length,
      movements: parsed.movements.length,
    );
  }

  ({List<Product> products, List<Movement> movements}) _parse(
      Map<String, dynamic> data,
      ) {
    try {
      return (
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