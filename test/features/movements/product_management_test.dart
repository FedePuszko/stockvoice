import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockvoice/core/database/app_database.dart';
import 'package:stockvoice/features/movements/data/history_repository.dart';
import 'package:stockvoice/features/movements/data/inventory_repository.dart';

void main() {
  late AppDatabase db;
  late InventoryRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = InventoryRepository(db);
  });

  tearDown(() => db.close());

  Future<Product> addProduct(String name, double qty) async {
    await repo.applyMovement(name: name, quantity: qty, type: MovementType.add);
    final all = await repo.watchProducts().first;
    return all.firstWhere((p) => p.name == name);
  }

  test('renombrar cambia el nombre y los comandos usan el nuevo', () async {
    final p = await addProduct('Fideos', 2);

    await repo.renameProduct(p.id, 'Tallarines');

    final r = await repo.applyMovement(
        name: 'tallarines', quantity: 1, type: MovementType.add);
    expect(r.productCreated, isFalse);
    expect(r.stockAfter, 3);
    expect((await repo.watchProducts().first).single.name, 'Tallarines');
  });

  test('renombrar a un nombre que ya usa otro producto da error', () async {
    await addProduct('Fideos', 2);
    final arroz = await addProduct('Arroz', 1);

    await expectLater(
      repo.renameProduct(arroz.id, ' FIDEOS '),
      throwsA(isA<ProductNameTakenException>()),
    );
  });

  test('un nombre vacío no se puede poner', () async {
    final p = await addProduct('Fideos', 2);
    expect(() => repo.renameProduct(p.id, '  '), throwsArgumentError);
  });

  test('borrar oculta el producto y deja un ajuste a 0 en el historial',
          () async {
        final p = await addProduct('Fideos', 3);

        await repo.deleteProduct(p.id);

        expect(await repo.watchProducts().first, isEmpty);
        final row = await db.select(db.products).getSingle();
        expect(row.stock, 0);
        expect(row.deletedAt, isNotNull);

        final movs = await db.select(db.movements).get();
        final borrado = movs.firstWhere((m) => m.rawText == 'Producto borrado');
        expect(borrado.type, 'ADJUST');
        expect(borrado.quantity, -3);
        expect(borrado.stockAfter, 0);
      });

  test('agregar un producto borrado lo reactiva desde cero', () async {
    final p = await addProduct('Fideos', 3);
    await repo.deleteProduct(p.id);

    final r = await repo.applyMovement(
        name: 'fideos', quantity: 2, type: MovementType.add);

    expect(r.productCreated, isTrue);
    expect(r.stockAfter, 2);
    expect((await repo.watchProducts().first).single.stock, 2);
  });

  test('el historial conserva los movimientos del producto borrado', () async {
    final p = await addProduct('Fideos', 3);
    await repo.deleteProduct(p.id);

    final entries = await HistoryRepository(db).watchMovements().first;

    expect(entries.length, 2); // el alta y el borrado
    expect(entries.every((e) => e.productName == 'Fideos'), isTrue);
  });
}