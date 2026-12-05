import '../../../core/utils/normalize_name.dart';

enum CommandAction { add, remove }

class ParsedCommand {
  const ParsedCommand({
    required this.action,
    required this.quantity,
    required this.productName,
  });

  final CommandAction action;
  final double quantity;
  final String productName;

  @override
  String toString() => 'ParsedCommand($action, $quantity, "$productName")';
}

class CommandParseException implements Exception {
  CommandParseException(this.message);
  final String message;

  @override
  String toString() => message;
}

const _addVerbs = {
  'agregar', 'agrega', 'agregue', 'sumar', 'suma', 'anadir', 'anade',
  'anadi', 'ingresar', 'ingresa', 'compre', 'compramos',
};

const _removeVerbs = {
  'sacar', 'saca', 'saque', 'quitar', 'quita', 'quite', 'restar', 'resta',
  'descontar', 'descuenta', 'retirar', 'retira', 'use', 'usamos', 'gaste',
  'consumi',
};

const _numberWords = {
  'un': 1.0, 'uno': 1.0, 'una': 1.0, 'dos': 2.0, 'tres': 3.0, 'cuatro': 4.0,
  'cinco': 5.0, 'seis': 6.0, 'siete': 7.0, 'ocho': 8.0, 'nueve': 9.0,
  'diez': 10.0, 'once': 11.0, 'doce': 12.0, 'trece': 13.0, 'catorce': 14.0,
  'quince': 15.0, 'dieciseis': 16.0, 'diecisiete': 17.0, 'dieciocho': 18.0,
  'diecinueve': 19.0, 'veinte': 20.0, 'medio': 0.5, 'media': 0.5,
};

const _containers = {
  'paquete', 'paquetes', 'botella', 'botellas', 'caja', 'cajas', 'lata',
  'latas', 'bolsa', 'bolsas', 'unidad', 'unidades', 'pack', 'packs',
  'frasco', 'frascos', 'tarro', 'tarros', 'sachet', 'sachets', 'kilo',
  'kilos', 'kg', 'litro', 'litros', 'gramo', 'gramos',
};

String _fold(String s) => removeAccents(s.toLowerCase());

double? _parseQuantity(String folded) {
  if (RegExp(r'^\d+([.,]\d+)?$').hasMatch(folded)) {
    return double.parse(folded.replaceAll(',', '.'));
  }
  return _numberWords[folded];
}

/// Interpreta frases como "Agregar 2 paquetes de fideos".
ParsedCommand parseCommand(String input) {
  final tokens = input
      .trim()
      .split(RegExp(r'\s+'))
      .map((t) => t.replaceAll(RegExp(r'^[.,;:!?¡¿]+|[.,;:!?¡¿]+$'), ''))
      .where((t) => t.isNotEmpty)
      .toList();

  if (tokens.isEmpty) throw CommandParseException('El comando está vacío');

  final verb = _fold(tokens.first);
  final CommandAction action;
  if (_addVerbs.contains(verb)) {
    action = CommandAction.add;
  } else if (_removeVerbs.contains(verb)) {
    action = CommandAction.remove;
  } else {
    throw CommandParseException('No entendí la acción "${tokens.first}"');
  }

  var rest = tokens.sublist(1);
  var quantity = 1.0;

  if (rest.isNotEmpty) {
    final q = _parseQuantity(_fold(rest.first));
    if (q != null) {
      quantity = q;
      rest = rest.sublist(1);
    }
  }

  // Saltea "paquetes de", "botella de", etc.
  if (rest.isNotEmpty && _containers.contains(_fold(rest.first))) {
    rest = rest.sublist(1);
    if (rest.isNotEmpty && (_fold(rest.first) == 'de' || _fold(rest.first) == 'del')) {
      rest = rest.sublist(1);
    }
  }

  if (rest.isEmpty) throw CommandParseException('Falta el nombre del producto');
  if (quantity <= 0) {
    throw CommandParseException('La cantidad debe ser mayor a 0');
  }

  final name = rest.join(' ');
  final display = name[0].toUpperCase() + name.substring(1);
  return ParsedCommand(action: action, quantity: quantity, productName: display);
}