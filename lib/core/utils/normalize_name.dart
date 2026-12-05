const _accents = {
  'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a',
  'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
  'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
  'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o',
  'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u',
  'ñ': 'n',
};

/// Convierte un nombre en una clave comparable: minúsculas, sin tildes,
/// sin espacios de más y sin plural simple ("fideos" -> "fideo").
String normalizeName(String input) {
  final lower = input.toLowerCase().trim();
  final sb = StringBuffer();
  for (final ch in lower.split('')) {
    sb.write(_accents[ch] ?? ch);
  }
  return sb
      .toString()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .map(_singularize)
      .join(' ');
}

String _singularize(String word) {
  var w = word;
  if (w.length > 3 && w.endsWith('s')) w = w.substring(0, w.length - 1);
  if (w.length > 3 && w.endsWith('e')) w = w.substring(0, w.length - 1);
  return w;
}

/// Quita tildes y diéresis, sin tocar nada más.
String removeAccents(String input) {
  final sb = StringBuffer();
  for (final ch in input.split('')) {
    sb.write(_accents[ch] ?? ch);
  }
  return sb.toString();
}