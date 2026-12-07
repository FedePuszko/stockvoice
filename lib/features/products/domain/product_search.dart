import '../../../core/utils/normalize_name.dart';

/// Indica si un producto coincide con lo que se escribió en el buscador.
///
/// - Ignora mayúsculas y tildes ("cafe" encuentra "Café").
/// - Busca coincidencias parciales ("fid" encuentra "Fideos").
/// - Ignora el plural simple ("fideos" encuentra "Fideo").
/// - Si se escriben varias palabras, el producto tiene que cumplir todas,
///   en cualquier orden ("aa pilas" encuentra "Pilas AA").
/// - Una búsqueda vacía coincide con todo.
bool matchesQuery(String productName, String query) {
  final words = query
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return true;

  final plain = removeAccents(productName.toLowerCase());
  final normalized = normalizeName(productName);

  return words.every((w) {
    final plainWord = removeAccents(w.toLowerCase());
    return plain.contains(plainWord) ||
        normalized.contains(normalizeName(w));
  });
}
