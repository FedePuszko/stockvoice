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
}