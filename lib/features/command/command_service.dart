import '../../core/utils/normalize_name.dart';
import '../categories/data/categories_repository.dart';
import '../movements/data/inventory_repository.dart';
import 'domain/command_parser.dart';

/// Une el intérprete con el repositorio: texto -> movimiento de stock.
class CommandService {
  CommandService(this._inventory, this._categories);

  final InventoryRepository _inventory;
  final CategoriesRepository _categories;

  Future<MovementResult> run(String text, {String source = 'text'}) async {
    final places = await _categories.watchCategories().first;
    final cmd = parseCommand(text, knownPlaces: places.map((p) => p.name));

    String? categoryId;
    final placeName = cmd.placeName;
    if (placeName != null) {
      final key = normalizeName(placeName);
      for (final p in places) {
        if (normalizeName(p.name) == key) categoryId = p.id;
      }
    }

    return _inventory.applyMovement(
      name: cmd.productName,
      quantity: cmd.quantity,
      type: cmd.action == CommandAction.add
          ? MovementType.add
          : MovementType.remove,
      source: source,
      rawText: text,
      categoryId: categoryId,
    );
  }
}