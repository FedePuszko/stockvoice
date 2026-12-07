import 'package:flutter_test/flutter_test.dart';
import 'package:stockvoice/features/products/domain/product_search.dart';

void main() {
  test('una búsqueda vacía o de espacios coincide con todo', () {
    expect(matchesQuery('Fideos', ''), isTrue);
    expect(matchesQuery('Fideos', '   '), isTrue);
  });

  test('ignora mayúsculas y minúsculas', () {
    expect(matchesQuery('Fideos', 'FIDEOS'), isTrue);
    expect(matchesQuery('fideos', 'Fid'), isTrue);
  });

  test('ignora tildes en cualquier dirección', () {
    expect(matchesQuery('Café molido', 'cafe'), isTrue);
    expect(matchesQuery('Cafe molido', 'café'), isTrue);
    expect(matchesQuery('Piña', 'pina'), isTrue);
  });

  test('acepta coincidencias parciales', () {
    expect(matchesQuery('Aceite de oliva', 'ace'), isTrue);
    expect(matchesQuery('Aceite de oliva', 'oliv'), isTrue);
  });

  test('ignora el plural simple', () {
    expect(matchesQuery('Fideo', 'fideos'), isTrue);
    expect(matchesQuery('Fideos', 'fideo'), isTrue);
    expect(matchesQuery('Pilas AA', 'pila'), isTrue);
  });

  test('con varias palabras tienen que estar todas, en cualquier orden', () {
    expect(matchesQuery('Pilas AA', 'pilas aa'), isTrue);
    expect(matchesQuery('Pilas AA', 'aa pilas'), isTrue);
    expect(matchesQuery('Pilas AA', 'pilas aaa'), isFalse);
  });

  test('no coincide con productos que no tienen nada que ver', () {
    expect(matchesQuery('Fideos', 'arroz'), isFalse);
    expect(matchesQuery('Leche', 'lechuga'), isFalse);
  });
}
