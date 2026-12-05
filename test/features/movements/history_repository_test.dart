import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockvoice/core/database/app_database.dart';
import 'package:stockvoice/features/movements/data/history_repository.dart';
import 'package:stockvoice/features/movements/data/inventory_repository.dart';

void main() {
  late AppDatabase db;
  late InventoryRepository inventory;
  late HistoryRepository history;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    inventory = InventoryRepository(db);
    history = HistoryRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('lista los movimientos con el más reciente primero', () async {
    await inventory.applyMovement(
      name: 'Aceite',
      quantity: 3,
      type: MovementType.add,
      rawText: 'agregar 3 aceites',
    );
    await inventory.applyMovement(
      name: 'Aceite',
      quantity: 1,
      type: MovementType.remove,
    );

    final list = await history.watchMovements().first;

    expect(list.length, 2);
    expect(list.first.movement.type, 'REMOVE');
    expect(list.first.productName, 'Aceite');
    expect(list.last.movement.rawText, 'agregar 3 aceites');
  });
}