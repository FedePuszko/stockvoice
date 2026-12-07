import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stockvoice/core/database/app_database.dart';
import 'package:stockvoice/features/movements/data/inventory_repository.dart';
import 'package:stockvoice/features/products/domain/low_stock.dart';

Product _product({required double stock, double? minStock}) {
  final now = DateTime(2026, 12, 6);
  return Product(
    id: 'p1',
    name: 'Fideos',
    nameNormalized: 'fideo',
    stock: stock,
    unit: null,
    minStock: minStock,
    categoryId: null,
    createdAt: now,
    updatedAt: now,
    deletedAt: null,
  );
}

void main() {
  group('isLowStock', () {
    test('sin mínimo nunca está por reponer', () {
      expect(isLowStock(_product(stock: 0)), isFalse);
    });

    test('con stock mayor al mínimo no está por reponer', () {
      expect(isLowStock(_product(stock: 3, minStock: 2)), isFalse);
    });

    test('con stock igual o menor al mínimo sí está por reponer', () {
      expect(isLowStock(_product(stock: 2, minStock: 2)), isTrue);
      expect(isLowStock(_product(stock: 0, minStock: 2)), isTrue);
    });
  });

  group('setMinStock', () {
    late AppDatabase db;
    late InventoryRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = InventoryRepository(db);
    });

    tearDown(() => db.close());

    test('guarda el mínimo y se puede quitar con null', () async {
      await repo.applyMovement(
          name: 'Fideos', quantity: 3, type: MovementType.add);
      final p = (await repo.watchProducts().first).single;

      await repo.setMinStock(p.id, 2);
      expect((await repo.watchProducts().first).single.minStock, 2);

      await repo.setMinStock(p.id, null);
      expect((await repo.watchProducts().first).single.minStock, isNull);
    });

    test('un mínimo negativo no se acepta', () async {
      await repo.applyMovement(
          name: 'Fideos', quantity: 3, type: MovementType.add);
      final p = (await repo.watchProducts().first).single;

      await expectLater(repo.setMinStock(p.id, -1), throwsArgumentError);
    });
  });
}