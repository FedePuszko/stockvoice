/// Redondea una cantidad a 3 decimales, para evitar los restos de la
/// aritmética de punto flotante (0.1 + 0.2 = 0.30000000000000004).
double roundQuantity(double v) => (v * 1000).roundToDouble() / 1000;

/// Muestra 3 en vez de 3.0, usa coma decimal ("1,5") y hasta 3 decimales.
String formatQuantity(double v) {
  final r = roundQuantity(v);
  if (r == r.roundToDouble()) return r.toInt().toString();
  final fixed = r.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '');
  return fixed.replaceAll('.', ',');
}

/// Fecha corta tipo "05/12 15:18".
String formatDateTime(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
}