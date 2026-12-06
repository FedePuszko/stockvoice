import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockvoice/core/database/app_database.dart';
import 'package:stockvoice/features/categories/data/categories_repository.dart';
import 'package:stockvoice/features/command/command_service.dart';
import 'package:stockvoice/features/movements/data/inventory_repository.dart';

void main() {
  late AppDatabase db;
  late CategoriesRepository categories;
  late InventoryRepository inventory;
  late CommandService service;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    categories = CategoriesRepository(db);
    inventory = InventoryRepository(db);
    service = CommandService(inventory, categories);
  });

  tearDown(() => db.close());

  test('agregar "a la despensa" crea el producto en ese lugar', () async {
    final despensa = await categories.createCategory('Despensa');

    final r = await service.run('agregar 2 fideos a la despensa');

    expect(r.productName, 'Fideos');
    final product = (await inventory.watchProducts().first).single;
    expect(product.categoryId, despensa.id);
    expect(product.stock, 2);
  });

  test('un lugar que no existe queda como parte del nombre', () async {
    await categories.createCategory('Despensa');

    await service.run('agregar papas a la crema');

    final product = (await inventory.watchProducts().first).single;
    expect(product.name, 'Papas a la crema');
    expect(product.categoryId, isNull);
  });

  test('agregar a un producto existente lo mueve al lugar indicado', () async {
    await categories.createCategory('Despensa');
    final cocina = await categories.createCategory('Cocina');
    await service.run('agregar 2 fideos a la despensa');

    await service.run('agregar 1 fideos en la cocina');

    final product = (await inventory.watchProducts().first).single;
    expect(product.stock, 3);
    expect(product.categoryId, cocina.id);
  });

  test('sacar con un lugar descuenta stock pero no cambia el lugar', () async {
    await categories.createCategory('Despensa');
    final cocina = await categories.createCategory('Cocina');
    await service.run('agregar 3 fideos a la cocina');

    await service.run('sacar 1 fideos de la despensa');

    final product = (await inventory.watchProducts().first).single;
    expect(product.stock, 2);
    expect(product.categoryId, cocina.id);
  });

  test('lugar de varias palabras', () async {
    final bano = await categories.createCategory('Baño de arriba');

    await service.run('agregar un jabón en el baño de arriba');

    final product = (await inventory.watchProducts().first).single;
    expect(product.name, 'Jabón');
    expect(product.categoryId, bano.id);
  });
}