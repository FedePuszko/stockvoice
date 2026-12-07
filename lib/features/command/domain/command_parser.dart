import '../../../core/utils/normalize_name.dart';

enum CommandAction { add, remove }

class ParsedCommand {
  const ParsedCommand({
    required this.action,
    required this.quantity,
    required this.productName,
    this.placeName,
  });

  final CommandAction action;
  final double quantity;
  final String productName;

  /// Lugar dicho en la frase ("a la despensa"), solo si es uno conocido.
  final String? placeName;

  @override
  String toString() =>
      'ParsedCommand($action, $quantity, "$productName", place: $placeName)';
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

bool _isDe(String token) {
  final folded = _fold(token);
  return folded == 'de' || folded == 'del';
}

/// ¿Empieza con "y medio" o "y media"? ("dos y medio", "un kilo y medio")
bool _startsWithAndHalf(List<String> tokens) {
  if (tokens.length < 2) return false;
  final second = _fold(tokens[1]);
  return _fold(tokens[0]) == 'y' && (second == 'medio' || second == 'media');
}

/// Cuántas palabras ocupa la preposición de lugar que empieza en [i]:
/// "a la" / "en el" / "de las" (2), "al" / "del" / "en" (1), o 0 si no hay.
int _placeMarkerLength(List<String> tokens, int i) {
  final a = _fold(tokens[i]);
  final b = i + 1 < tokens.length ? _fold(tokens[i + 1]) : null;
  if ((a == 'a' || a == 'en' || a == 'de') &&
      (b == 'la' || b == 'el' || b == 'las' || b == 'los')) {
    return 2;
  }
  if (a == 'al' || a == 'del' || a == 'en') return 1;
  return 0;
}

/// Interpreta frases como "Agregar 2 paquetes de fideos a la despensa".
///
/// [knownPlaces] son los nombres de lugares que existen. El lugar solo se
/// reconoce si lo que sigue a la preposición es exactamente uno de ellos;
/// si no, todo el texto queda como nombre del producto.
ParsedCommand parseCommand(
    String input, {
      Iterable<String> knownPlaces = const [],
    }) {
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
  var hasQuantity = false;
  var halfAdded = false;

  if (rest.isNotEmpty) {
    final q = _parseQuantity(_fold(rest.first));
    if (q != null) {
      quantity = q;
      hasQuantity = true;
      rest = rest.sublist(1);
    }
  }

  // "dos y medio kilos de harina"
  if (hasQuantity && _startsWithAndHalf(rest)) {
    quantity += 0.5;
    halfAdded = true;
    rest = rest.sublist(2);
  }

  // Saltea "paquetes de", "botella de", etc.
  if (rest.isNotEmpty && _containers.contains(_fold(rest.first))) {
    rest = rest.sublist(1);
    // "un kilo y medio de harina"
    if (hasQuantity && !halfAdded && _startsWithAndHalf(rest)) {
      quantity += 0.5;
      halfAdded = true;
      rest = rest.sublist(2);
    }
    if (rest.isNotEmpty && _isDe(rest.first)) {
      rest = rest.sublist(1);
    }
  }

  // Saltea un "de" suelto después de la cantidad: "agregar 1,5 de arroz".
  if (rest.isNotEmpty && _isDe(rest.first)) {
    rest = rest.sublist(1);
  }

  if (rest.isEmpty) throw CommandParseException('Falta el nombre del producto');
  if (quantity <= 0) {
    throw CommandParseException('La cantidad debe ser mayor a 0');
  }

  // Busca "a la despensa", "en el baño de arriba", etc. al final de la frase.
  // Se prueba desde la preposición más temprana, así gana el lugar más largo.
  String? placeName;
  var nameTokens = rest;
  final known = {for (final p in knownPlaces) normalizeName(p): p};
  if (known.isNotEmpty) {
    for (var i = 1; i < rest.length; i++) {
      final markerLength = _placeMarkerLength(rest, i);
      if (markerLength == 0) continue;
      final suffix = rest.sublist(i + markerLength);
      if (suffix.isEmpty) continue;
      final match = known[normalizeName(suffix.join(' '))];
      if (match != null) {
        placeName = match;
        nameTokens = rest.sublist(0, i);
        break;
      }
    }
  }

  final name = nameTokens.join(' ');
  final display = name[0].toUpperCase() + name.substring(1);
  return ParsedCommand(
    action: action,
    quantity: quantity,
    productName: display,
    placeName: placeName,
  );
}