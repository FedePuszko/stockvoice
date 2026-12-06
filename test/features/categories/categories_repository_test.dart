import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockvoice/core/database/app_database.dart';
import 'package:stockvoice/features/categories/data/categories_repository.dart';
import 'package:stockvoice/features/movements/data/inventory_repository.dart';

void main() {
  late AppDatabase db;
  late CategoriesRepository categories;
  late InventoryRepository inventory;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    categories = CategoriesRepository(db);
    inventory = InventoryRepository(db);
  });

  tearDown(() => db.close());

  test('crear un lugar que ya existe devuelve el mismo', () async {
    final a = await categories.createCategory('Despensa');
    final b = await categories.createCategory('  despensa ');

    expect(b.id, a.id);
    expect((await categories.watchCategories().first).length, 1);
  });

  test('un nombre vacío no se puede crear', () async {
    expect(() => categories.createCategory('   '), throwsArgumentError);
  });

  test('buscar por nombre ignora mayúsculas y espacios; si no hay, null',
          () async {
        final despensa = await categories.createCategory('Despensa');

        final found = await categories.findByName('  DESPENSA ');
        expect(found?.id, despensa.id);
        expect(await categories.findByName('Cocina'), isNull);
      });

  test('asignar un lugar a un producto', () async {
    await inventory.applyMovement(
        name: 'fideos', quantity: 2, type: MovementType.add);
    final product = (await inventory.watchProducts().first).single;
    final place = await categories.createCategory('Despensa');

    await categories.setProductCategory(product.id, place.id);

    final updated = (await inventory.watchProducts().first).single;
    expect(updated.categoryId, place.id);
  });

  test('borrar un lugar deja el producto sin lugar, pero no lo borra',
          () async {
        await inventory.applyMovement(
            name: 'fideos', quantity: 2, type: MovementType.add);
        final product = (await inventory.watchProducts().first).single;
        final place = await categories.createCategory('Despensa');
        await categories.setProductCategory(product.id, place.id);

        await categories.deleteCategory(place.id);

        final updated = (await inventory.watchProducts().first).single;
        expect(updated.categoryId, isNull);
        expect(await categories.watchCategories().first, isEmpty);
      });

  test('renombrar un lugar cambia su nombre y mantiene el id', () async {
    final place = await categories.createCategory('Despensa');

    await categories.renameCategory(place.id, 'Alacena');

    final list = await categories.watchCategories().first;
    expect(list.single.name, 'Alacena');
    expect(list.single.id, place.id);
    // Y ahora "alacena" es el mismo lugar, no uno nuevo.
    final again = await categories.createCategory('alacena');
    expect(again.id, place.id);
  });

  test('renombrar a un nombre que ya usa otro lugar da error', () async {
    await categories.createCategory('Cocina');
    final despensa = await categories.createCategory('Despensa');

    await expectLater(
      categories.renameCategory(despensa.id, ' cocina '),
      throwsA(isA<CategoryAlreadyExistsException>()),
    );
    expect((await categories.watchCategories().first).length, 2);
  });

  test('renombrar solo cambiando mayúsculas está permitido', () async {
    final place = await categories.createCategory('despensa');

    await categories.renameCategory(place.id, 'Despensa');

    final list = await categories.watchCategories().first;
    expect(list.single.name, 'Despensa');
  });
}