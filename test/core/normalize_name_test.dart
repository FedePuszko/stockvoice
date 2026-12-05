import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockvoice/core/database/app_database.dart';
import 'package:stockvoice/features/movements/data/inventory_repository.dart';

void main() {
  late AppDatabase db;
  late InventoryRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = InventoryRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('agregar a un producto inexistente lo crea', () async {
    final r = await repo.applyMovement(
      name: 'Fideos',
      quantity: 2,
      type: MovementType.add,
    );
    expect(r.productCreated, isTrue);
    expect(r.stockAfter, 2);
  });

  test('agregar y sacar actualiza stock e historial', () async {
    await repo.applyMovement(
        name: 'Aceite', quantity: 3, type: MovementType.add);
    final r = await repo.applyMovement(
        name: 'Aceite', quantity: 1, type: MovementType.remove);
    expect(r.stockAfter, 2);

    final movs = await db.select(db.movements).get();
    expect(movs.length, 2);
    expect(movs.map((m) => m.type), containsAll(['CREATE', 'REMOVE']));
  });

  test('singular y plural son el mismo producto', () async {
    await repo.applyMovement(
        name: 'Fideos', quantity: 2, type: MovementType.add);
    final r = await repo.applyMovement(
        name: 'fideo', quantity: 1, type: MovementType.add);
    expect(r.productCreated, isFalse);
    expect(r.stockAfter, 3);
    expect((await db.select(db.products).get()).length, 1);
  });

  test('no deja el stock en negativo', () async {
    await repo.applyMovement(
        name: 'Tornillos', quantity: 2, type: MovementType.add);
    await expectLater(
      repo.applyMovement(
          name: 'tornillos', quantity: 5, type: MovementType.remove),
      throwsA(isA<InsufficientStockException>()),
    );
    final p = await db.select(db.products).getSingle();
    expect(p.stock, 2);
  });

  test('sacar de un producto inexistente falla', () async {
    await expectLater(
      repo.applyMovement(
          name: 'Harina', quantity: 1, type: MovementType.remove),
      throwsA(isA<ProductNotFoundException>()),
    );
  });

  test('deshacer una suma devuelve el stock anterior', () async {
    await repo.applyMovement(
        name: 'Arroz', quantity: 3, type: MovementType.add);
    final r = await repo.applyMovement(
        name: 'Arroz', quantity: 2, type: MovementType.add);
    final undo = await repo.undoMovement(r.movementId);
    expect(undo.stockAfter, 3);
  });

  test('deshacer una resta devuelve el stock', () async {
    await repo.applyMovement(
        name: 'Leche', quantity: 4, type: MovementType.add);
    final r = await repo.applyMovement(
        name: 'Leche', quantity: 1, type: MovementType.remove);
    final undo = await repo.undoMovement(r.movementId);
    expect(undo.stockAfter, 4);
  });

  test('deshacer la creación oculta el producto', () async {
    final r = await repo.applyMovement(
        name: 'Tuercas', quantity: 5, type: MovementType.add);
    await repo.undoMovement(r.movementId);
    final visibles = await repo.watchProducts().first;
    expect(visibles, isEmpty);
  });

  test('no deshace si el stock quedaría negativo', () async {
    final r = await repo.applyMovement(
        name: 'Clavos', quantity: 3, type: MovementType.add);
    await repo.applyMovement(
        name: 'Clavos', quantity: 2, type: MovementType.remove);
    await expectLater(
      repo.undoMovement(r.movementId),
      throwsA(isA<InsufficientStockException>()),
    );
  });
}