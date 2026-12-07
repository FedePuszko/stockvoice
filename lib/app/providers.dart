import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../features/backup/data/backup_repository.dart';
import '../features/categories/data/categories_repository.dart';
import '../features/command/command_service.dart';
import '../features/movements/data/history_repository.dart';
import '../features/movements/data/inventory_repository.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final inventoryRepositoryProvider = Provider<InventoryRepository>(
      (ref) => InventoryRepository(ref.watch(databaseProvider)),
);

final categoriesRepositoryProvider = Provider<CategoriesRepository>(
      (ref) => CategoriesRepository(ref.watch(databaseProvider)),
);

final historyRepositoryProvider = Provider<HistoryRepository>(
      (ref) => HistoryRepository(ref.watch(databaseProvider)),
);

final backupRepositoryProvider = Provider<BackupRepository>(
      (ref) => BackupRepository(ref.watch(databaseProvider)),
);

final commandServiceProvider = Provider<CommandService>(
      (ref) => CommandService(
    ref.watch(inventoryRepositoryProvider),
    ref.watch(categoriesRepositoryProvider),
  ),
);

final productsProvider = StreamProvider<List<Product>>(
      (ref) => ref.watch(inventoryRepositoryProvider).watchProducts(),
);

final categoriesProvider = StreamProvider<List<Category>>(
      (ref) => ref.watch(categoriesRepositoryProvider).watchCategories(),
);

final movementsProvider = StreamProvider<List<MovementEntry>>(
      (ref) => ref.watch(historyRepositoryProvider).watchMovements(),
);

/// Movimientos de los últimos [days] días (para el dashboard).
final periodMovementsProvider =
    StreamProvider.family<List<MovementEntry>, int>(
  (ref, days) => ref.watch(historyRepositoryProvider).watchMovements(
        since: DateTime.now().subtract(Duration(days: days)),
      ),
);
