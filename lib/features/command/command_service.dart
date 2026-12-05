import '../movements/data/inventory_repository.dart';
import 'domain/command_parser.dart';

/// Une el intérprete con el repositorio: texto -> movimiento de stock.
class CommandService {
  CommandService(this._repo);

  final InventoryRepository _repo;

  Future<MovementResult> run(String text, {String source = 'text'}) async {
    final cmd = parseCommand(text);
    return _repo.applyMovement(
      name: cmd.productName,
      quantity: cmd.quantity,
      type: cmd.action == CommandAction.add
          ? MovementType.add
          : MovementType.remove,
      source: source,
      rawText: text,
    );
  }
}