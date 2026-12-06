import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockvoice/core/database/app_database.dart';
import 'package:stockvoice/features/backup/data/backup_repository.dart';
import 'package:stockvoice/features/categories/data/categories_repository.dart';
import 'package:stockvoice/features/movements/data/inventory_repository.dart';

void main() {
  late AppDatabase db;
  late InventoryRepository inventory;
  late BackupRepository backup;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    inventory = InventoryRepository(db);
    backup = BackupRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('exportar e importar en otra base conserva todo', () async {
    await inventory.applyMovement(
      name: 'Fideos',
      quantity: 2,
      type: MovementType.add,
      rawText: 'agregar 2 fideos',
    );
    await inventory.applyMovement(
      name: 'Fideos',
      quantity: 1,
      type: MovementType.remove,
    );
    final json = await backup.exportJson();

    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final summary = await BackupRepository(other).importJson(json);

    expect(summary.products, 1);
    expect(summary.movements, 2);
    final p = await other.select(other.products).getSingle();
    expect(p.name, 'Fideos');
    expect(p.stock, 1);
  });

  test('los lugares y su asignación viajan en el respaldo', () async {
    final categories = CategoriesRepository(db);
    await inventory.applyMovement(
        name: 'Fideos', quantity: 2, type: MovementType.add);
    final product = (await inventory.watchProducts().first).single;
    final place = await categories.createCategory('Despensa');
    await categories.setProductCategory(product.id, place.id);
    final json = await backup.exportJson();

    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final summary = await BackupRepository(other).importJson(json);

    expect(summary.categories, 1);
    final restoredPlace = await other.select(other.categories).getSingle();
    expect(restoredPlace.name, 'Despensa');
    final restoredProduct = await other.select(other.products).getSingle();
    expect(restoredProduct.categoryId, restoredPlace.id);
  });

  test('un respaldo viejo (versión 1, sin lugares) se sigue importando',
          () async {
        final viejo = jsonEncode({
          'app': 'stockvoice',
          'formatVersion': 1,
          'products': [],
          'movements': [],
        });

        final summary = await backup.importJson(viejo);

        expect(summary.products, 0);
        expect(summary.categories, 0);
      });

  test('importar reemplaza lo que había', () async {
    await inventory.applyMovement(
        name: 'Aceite', quantity: 5, type: MovementType.add);
    final json = await backup.exportJson();
    await inventory.applyMovement(
        name: 'Harina', quantity: 1, type: MovementType.add);

    await backup.importJson(json);

    final names = (await db.select(db.products).get()).map((p) => p.name);
    expect(names, ['Aceite']);
  });

  test('rechaza archivos que no son respaldos', () async {
    await expectLater(
      backup.importJson('hola'),
      throwsA(isA<BackupFormatException>()),
    );
    await expectLater(
      backup.importJson('{"app":"otra"}'),
      throwsA(isA<BackupFormatException>()),
    );
    await expectLater(
      backup.importJson(
        jsonEncode({'app': 'stockvoice', 'formatVersion': 99}),
      ),
      throwsA(isA<BackupFormatException>()),
    );
  });

  test('un respaldo dañado no borra los datos actuales', () async {
    await inventory.applyMovement(
        name: 'Arroz', quantity: 2, type: MovementType.add);
    final roto = jsonEncode({
      'app': 'stockvoice',
      'formatVersion': 1,
      'products': 'mal',
      'movements': [],
    });

    await expectLater(
      backup.importJson(roto),
      throwsA(isA<BackupFormatException>()),
    );
    expect((await db.select(db.products).get()).length, 1);
  });
}