const _bulanIndonesia = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _formatDots(int number) {
  final negative = number < 0;
  final digits = number.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return negative ? '-$buffer' : buffer.toString();
}

String _formatTenths(int tenths) {
  final whole = tenths ~/ 10;
  final frac = tenths % 10;
  if (frac == 0) {
    return '$whole';
  }
  return '$whole,$frac';
}

/// Sama dengan `journal.formatting.rupiah`: misal `Rp 210.000`.
String formatRupiah(int? value) {
  return 'Rp ${_formatDots(value ?? 0)}';
}

/// Sama dengan `journal.formatting.rupiah_short`: misal `Rp 2,1 juta` / `Rp 1,3 miliar`.
String formatRupiahShort(int? value) {
  final number = value ?? 0;
  if (number < 1000000) {
    return formatRupiah(number);
  }
  final millionTenths = (number * 10 + 500000) ~/ 1000000;
  if (millionTenths < 10000) {
    return 'Rp ${_formatTenths(millionTenths)} juta';
  }
  final billionTenths = (number * 10 + 500000000) ~/ 1000000000;
  return 'Rp ${_formatTenths(billionTenths)} miliar';
}

/// Sama dengan `journal.formatting.kg`: 2 desimal ROUND_HALF_UP, nol di belakang dibuang.
String formatKg(num? value) {
  final scaled = ((value ?? 0) * 100).round();
  final whole = scaled ~/ 100;
  final frac = scaled % 100;
  if (frac == 0) {
    return '$whole kg';
  }
  if (frac % 10 == 0) {
    return '$whole,${frac ~/ 10} kg';
  }
  return '$whole,${frac.toString().padLeft(2, '0')} kg';
}

DateTime? parseIsoDate(String? raw) {
  if (raw == null || raw.isEmpty) {
    return null;
  }
  return DateTime.tryParse(raw);
}

String formatIsoDate(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Sama dengan `journal.formatting.short_date`: misal `20 Sep 2026`.
String formatShortDate(DateTime? date) {
  if (date == null) {
    return '';
  }
  return '${date.day} ${_bulanIndonesia[date.month - 1]} ${date.year}';
}
