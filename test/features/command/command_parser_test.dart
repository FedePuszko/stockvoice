import 'package:flutter_test/flutter_test.dart';
import 'package:stockvoice/features/command/domain/command_parser.dart';

void main() {
  final cases = <String, (CommandAction, double, String)>{
    'Agregar 2 paquetes de fideos': (CommandAction.add, 2, 'Fideos'),
    'Sacar una botella de aceite': (CommandAction.remove, 1, 'Aceite'),
    'Agregar 4 tornillos': (CommandAction.add, 4, 'Tornillos'),
    'Agregar un monitor Samsung': (CommandAction.add, 1, 'Monitor Samsung'),
    'Sacar dos pilas AA': (CommandAction.remove, 2, 'Pilas AA'),
    'agrega 2,5 kilos de harina.': (CommandAction.add, 2.5, 'Harina'),
    'Usé una lata de atún': (CommandAction.remove, 1, 'Atún'),
    'agregar leche': (CommandAction.add, 1, 'Leche'),
    // Un "de" suelto después de la cantidad no es parte del nombre.
    'agregar 1,5 de arroz': (CommandAction.add, 1.5, 'Arroz'),
    'sacar 2 de leche': (CommandAction.remove, 2, 'Leche'),
    'agregar medio de queso': (CommandAction.add, 0.5, 'Queso'),
    // "y medio" / "y media".
    'agregar dos y medio kilos de harina': (CommandAction.add, 2.5, 'Harina'),
    'agregar un kilo y medio de harina': (CommandAction.add, 1.5, 'Harina'),
    'sacar 1 y media botella de aceite': (CommandAction.remove, 1.5, 'Aceite'),
    'agregar 2 y medio de arroz': (CommandAction.add, 2.5, 'Arroz'),
  };

  cases.forEach((phrase, expected) {
    test('interpreta: $phrase', () {
      final c = parseCommand(phrase);
      expect(c.action, expected.$1);
      expect(c.quantity, expected.$2);
      expect(c.productName, expected.$3);
    });
  });

  for (final bad in ['', 'hola mundo', 'agregar', 'agregar 0 tornillos']) {
    test('rechaza: "$bad"', () {
      expect(() => parseCommand(bad), throwsA(isA<CommandParseException>()));
    });
  }

  group('con lugares', () {
    const places = ['Despensa', 'Cocina', 'Baño de arriba', 'Freezer'];

    test('"a la despensa" separa el lugar del producto', () {
      final c = parseCommand(
        'Agregar 2 paquetes de fideos a la despensa',
        knownPlaces: places,
      );
      expect(c.productName, 'Fideos');
      expect(c.quantity, 2);
      expect(c.placeName, 'Despensa');
    });

    test('un "de" suelto y un lugar juntos', () {
      final c = parseCommand(
        'agregar 3 de fideos a la despensa',
        knownPlaces: places,
      );
      expect(c.productName, 'Fideos');
      expect(c.quantity, 3);
      expect(c.placeName, 'Despensa');
    });

    test('lugar de varias palabras: "en el baño de arriba"', () {
      final c = parseCommand(
        'agregar un jabón en el baño de arriba',
        knownPlaces: places,
      );
      expect(c.productName, 'Jabón');
      expect(c.placeName, 'Baño de arriba');
    });

    test('al sacar también se reconoce: "de la cocina"', () {
      final c = parseCommand(
        'sacar aceite de la cocina',
        knownPlaces: places,
      );
      expect(c.action, CommandAction.remove);
      expect(c.productName, 'Aceite');
      expect(c.placeName, 'Cocina');
    });

    test('"al freezer" (masculino)', () {
      final c = parseCommand('agregar 3 hielos al freezer', knownPlaces: places);
      expect(c.productName, 'Hielos');
      expect(c.placeName, 'Freezer');
    });

    test('si el lugar no existe, todo queda como nombre del producto', () {
      final c = parseCommand(
        'agregar papas a la crema',
        knownPlaces: places,
      );
      expect(c.productName, 'Papas a la crema');
      expect(c.placeName, isNull);
    });
  });
}