/// Muestra 3 en vez de 3.0, y deja los decimales cuando hacen falta.
String formatQuantity(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toString();

/// Fecha corta tipo "05/12 15:18".
String formatDateTime(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
}