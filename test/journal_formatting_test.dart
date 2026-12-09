import 'package:flutter_test/flutter_test.dart';
import 'package:sparein_mobile/modules/journal/journal_formatting.dart';

void main() {
  test('formatRupiah memformat angka ribuan dengan titik', () {
    expect(formatRupiah(210000), 'Rp 210.000');
    expect(formatRupiah(0), 'Rp 0');
    expect(formatRupiah(null), 'Rp 0');
  });

  test('formatRupiahShort memformat juta dan miliar dengan pembulatan web', () {
    expect(formatRupiahShort(210000), 'Rp 210.000');
    expect(formatRupiahShort(2100000), 'Rp 2,1 juta');
    expect(formatRupiahShort(3500000), 'Rp 3,5 juta');
    expect(formatRupiahShort(2000000), 'Rp 2 juta');
    expect(formatRupiahShort(1250000000), 'Rp 1,3 miliar');
  });

  test('formatKg memakai koma dan membuang nol di belakang', () {
    expect(formatKg(0.20), '0,2 kg');
    expect(formatKg(0.25), '0,25 kg');
    expect(formatKg(12), '12 kg');
    expect(formatKg(0), '0 kg');
  });

  test('formatShortDate memakai singkatan bulan Indonesia', () {
    expect(formatShortDate(DateTime(2026, 9, 20)), '20 Sep 2026');
    expect(formatShortDate(DateTime(2026, 8, 3)), '3 Agu 2026');
    expect(formatShortDate(null), '');
  });
}
