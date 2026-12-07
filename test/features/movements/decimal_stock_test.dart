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

  tearDown(() => db.close());

  test('sumar 0,1 y 0,2 da exactamente 0,3', () async {
    await repo.applyMovement(
        name: 'Harina', quantity: 0.1, type: MovementType.add);
    final r = await repo.applyMovement(
        name: 'Harina', quantity: 0.2, type: MovementType.add);

    expect(r.stockAfter, 0.3);
    expect((await repo.watchProducts().first).single.stock, 0.3);
  });

  test('sacar todo lo que hay con decimales deja 0 exacto', () async {
    await repo.applyMovement(
        name: 'Harina', quantity: 0.1, type: MovementType.add);
    await repo.applyMovement(
        name: 'Harina', quantity: 0.2, type: MovementType.add);

    final r = await repo.applyMovement(
        name: 'Harina', quantity: 0.3, type: MovementType.remove);

    expect(r.stockAfter, 0);
  });

  test('el error de stock insuficiente muestra los números con coma',
          () async {
        await repo.applyMovement(
            name: 'Harina', quantity: 1.5, type: MovementType.add);

        await expectLater(
          repo.applyMovement(
              name: 'Harina', quantity: 2, type: MovementType.remove),
          throwsA(
            isA<InsufficientStockException>().having(
                  (e) => e.toString(),
              'mensaje',
              contains('hay 1,5'),
            ),
          ),
        );
      });
}