import 'package:flutter_test/flutter_test.dart';
import 'package:stockvoice/core/utils/normalize_name.dart';

void main() {
  test('ignora mayúsculas, tildes y espacios', () {
    expect(normalizeName('  Limón '), 'limon');
  });

  test('singular y plural dan la misma clave', () {
    expect(normalizeName('Fideos'), normalizeName('fideo'));
    expect(normalizeName('Paquetes'), normalizeName('paquete'));
    expect(normalizeName('Tornillos'), normalizeName('tornillo'));
    expect(normalizeName('Aceites'), normalizeName('aceite'));
  });

  test('maneja varias palabras', () {
    expect(normalizeName('Pilas AA'), 'pila aa');
  });
}