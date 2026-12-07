import 'package:flutter_test/flutter_test.dart';
import 'package:stockvoice/core/utils/format.dart';

void main() {
  group('formatQuantity', () {
    test('un entero se muestra sin decimales', () {
      expect(formatQuantity(3), '3');
      expect(formatQuantity(0), '0');
    });

    test('los decimales usan coma', () {
      expect(formatQuantity(1.5), '1,5');
      expect(formatQuantity(2.25), '2,25');
    });

    test('el ruido de punto flotante no se ve', () {
      expect(formatQuantity(0.1 + 0.2), '0,3');
    });

    test('muestra hasta 3 decimales', () {
      expect(formatQuantity(2.3456), '2,346');
    });

    test('los negativos conservan el signo', () {
      expect(formatQuantity(-1.5), '-1,5');
    });
  });

  test('roundQuantity redondea a 3 decimales', () {
    expect(roundQuantity(0.1 + 0.2), 0.3);
    expect(roundQuantity(1.5), 1.5);
  });
}