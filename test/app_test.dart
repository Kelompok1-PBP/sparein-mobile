import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sparein_mobile/main.dart';

void main() {
  testWidgets('bottom bar berpindah ke tiap halaman modul', (tester) async {
    await tester.pumpWidget(const SpareinApp());
    const titles = {
      'Devices': 'Perangkat',
      'Diagnostics': 'Diagnosa masalah',
      'Perangkat': 'Perangkat',
      'Diagnosa': 'Diagnosa masalah',
      'Panduan': 'Panduan Perbaikan',
      'Suku Cadang': 'Cek suku cadang yang cocok dan toko yang menjualnya.',
      'Jurnal': 'Jurnal Perbaikan',
    };
    for (final MapEntry(key: tab, value: title) in titles.entries) {
      await tester.tap(find.widgetWithText(NavigationDestination, tab));
      await tester.pumpAndSettle();
      // judul bisa di AppBar atau di PageHeader, yang penting kelihatan
      expect(find.text(title), findsWidgets);
    }
  });
}
