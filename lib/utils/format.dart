/// 1500000 -> "Rp 1.500.000"
String formatRp(num value) {
  final negative = value < 0;
  final s = value.round().abs().toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    final left = s.length - i;
    buf.write(s[i]);
    if (left > 1 && left % 3 == 1) buf.write('.');
  }
  return '${negative ? '-' : ''}Rp $buf';
}

/// DateTime -> "07/12/2026 14:05"
String formatTanggal(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}