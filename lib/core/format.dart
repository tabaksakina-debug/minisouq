/// Convertit un prix en centimes (entier) en texte lisible.
/// Exemple : 450000 -> "4 500,00 DZD"
String formatPrice(int centimes, {String currency = 'DZD'}) {
  final negative = centimes < 0;
  final abs = centimes.abs();
  final units = abs ~/ 100;
  final cents = abs % 100;
  final grouped = units
      .toString()
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ' ');
  final c = cents.toString().padLeft(2, '0');
  return '${negative ? '-' : ''}$grouped,$c $currency';
}

/// Date lisible : 11/11/2026 14:05
String formatDate(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}
