import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/modules/journal/journal_form_page.dart';
import 'package:sparein_mobile/modules/journal/journal_models.dart';
import 'package:sparein_mobile/modules/journal/journal_service.dart';

const _options = {
  'devices': [
    {'slug': 'iphone-12', 'name': 'iPhone 12'},
    {'slug': 'pixel-6', 'name': 'Pixel 6'},
  ],
  'guides': [
    {
      'slug': 'ganti-baterai-iphone-12',
      'title': 'Ganti baterai iPhone 12',
      'device': 'iphone-12',
      'device_name': 'iPhone 12',
    },
  ],
  'prefill': null,
};

Map<String, dynamic> _log({
  int id = 7,
  String title = 'Ganti LCD',
  String status = 'planned',
  String? device = 'pixel-6',
  String? deviceName = 'Pixel 6',
}) => {
  'id': id,
  'title': title,
  'status': status,
  'status_label': status,
  'cost_spent': 0,
  'notes': '',
  'repaired_at': '2026-12-01',
  'device': device,
  'device_name': deviceName,
  'guide': null,
  'guide_title': null,
  'impact': null,
};

/// Halaman pembuka sederhana biar hasil pop dari form bisa dicek.
class _Host extends StatefulWidget {
  const _Host({required this.service, this.existing, this.guideSlug});

  final JournalService service;
  final RepairLogItem? existing;
  final String? guideSlug;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  Object? result = 'belum';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Text(
            'hasil: ${result is RepairLogItem ? (result! as RepairLogItem).title : result}',
          ),
          TextButton(
            onPressed: () async {
              final value = await Navigator.of(context).push<RepairLogItem>(
                MaterialPageRoute(
                  builder: (_) => JournalFormPage(
                    service: widget.service,
                    existing: widget.existing,
                    initialGuideSlug: widget.guideSlug,
                  ),
                ),
              );
              setState(() => result = value);
            },
            child: const Text('buka form'),
          ),
        ],
      ),
    );
  }
}

Future<void> _open(
  WidgetTester tester,
  MockClient client, {
  RepairLogItem? existing,
  String? guideSlug,
}) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: _Host(
        service: JournalService(baseUrl: 'http://host', client: client),
        existing: existing,
        guideSlug: guideSlug,
      ),
    ),
  );
  await tester.tap(find.text('buka form'));
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) async {
  final button = find.text('Simpan catatan');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('validasi di aplikasi menahan kiriman yang belum lengkap', (
    tester,
  ) async {
    var posted = false;
    await _open(
      tester,
      MockClient((req) async {
        if (req.method == 'POST') posted = true;
        return http.Response(jsonEncode(_options), 200);
      }),
    );

    expect(find.text('Catat perbaikan'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), '');
    await _save(tester);

    expect(find.text('Judul wajib diisi.'), findsOneWidget);
    expect(find.text('Isi biaya, atau 0 kalau gratis.'), findsOneWidget);
    expect(
      find.text('Isi panduan atau perangkat biar dampaknya bisa dihitung.'),
      findsOneWidget,
    );
    expect(posted, isFalse);

    // kolom biaya cuma menerima angka, tanda minus dan huruf dibuang
    await tester.enterText(find.byType(TextField).at(1), '-5abc');
    await tester.pump();
    expect(find.text('5'), findsOneWidget);

    // judul dibatasi maxLength 120, jadi teks yang lebih panjang terpotong
    await tester.enterText(find.byType(TextField).first, 'a' * 130);
    await tester.pump();
    final title = tester.widget<TextField>(find.byType(TextField).first);
    expect(title.controller!.text.length, 120);
  });

  testWidgets('pilih panduan mengisi perangkat, lalu simpan mengirim JSON', (
    tester,
  ) async {
    Map<String, dynamic>? body;
    await _open(
      tester,
      MockClient((req) async {
        if (req.method == 'POST') {
          body = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode(_log(title: body!['title'] as String)),
            201,
          );
        }
        return http.Response(jsonEncode(_options), 200);
      }),
    );

    await tester.enterText(find.byType(TextField).first, 'Ganti baterai');
    await tester.tap(find.text('Tanpa panduan').first);
    await tester.pumpAndSettle();
    expect(find.text('Cari panduan'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'baterai');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ganti baterai iPhone 12').last);
    await tester.pumpAndSettle();

    expect(find.text('iPhone 12'), findsOneWidget);
    await tester.tap(find.text('Berhasil'));
    await tester.pumpAndSettle();
    await _save(tester);

    expect(body!['guide'], 'ganti-baterai-iphone-12');
    expect(body!['device'], 'iphone-12');
    expect(body!['status'], 'succeeded');
    expect(find.text('hasil: Ganti baterai'), findsOneWidget);
  });

  testWidgets('pilih perangkat lalu kosongkan lagi lewat picker', (
    tester,
  ) async {
    await _open(
      tester,
      MockClient((req) async => http.Response(jsonEncode(_options), 200)),
    );

    await tester.tap(find.text('Pilih perangkat'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'zzz');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pixel 6'));
    await tester.pumpAndSettle();
    expect(find.text('Pixel 6'), findsOneWidget);

    await tester.tap(find.text('Pixel 6'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih perangkat (kosongkan)'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih perangkat'), findsOneWidget);

    await tester.tap(find.text('Tanpa panduan').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ganti baterai iPhone 12'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ganti baterai iPhone 12'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tanpa panduan').last);
    await tester.pumpAndSettle();
    expect(find.text('Ganti baterai iPhone 12'), findsNothing);
  });

  testWidgets('tanggal bisa diganti lewat date picker', (tester) async {
    await _open(
      tester,
      MockClient((req) async => http.Response(jsonEncode(_options), 200)),
    );
    final dateTile = find.byIcon(Icons.calendar_today_outlined);
    // ikon kalender pertama milik kartu status Direncanakan
    await tester.ensureVisible(dateTile.last);
    await tester.tap(dateTile.last);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('error 400 dari server tampil di kolomnya', (tester) async {
    await _open(
      tester,
      MockClient((req) async {
        if (req.method == 'POST') {
          return http.Response(
            jsonEncode({
              'repaired_at': [
                'Tanggal perbaikan yang berhasil tidak bisa di masa depan.',
              ],
            }),
            400,
          );
        }
        return http.Response(jsonEncode(_options), 200);
      }),
    );
    await tester.enterText(find.byType(TextField).first, 'Ganti LCD');
    await tester.tap(find.text('Pilih perangkat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pixel 6'));
    await tester.pumpAndSettle();
    await _save(tester);

    expect(
      find.text('Tanggal perbaikan yang berhasil tidak bisa di masa depan.'),
      findsOneWidget,
    );
    expect(find.text('Simpan catatan'), findsOneWidget);
  });

  testWidgets('error umum dan gagal jaringan tampil di kotak atas', (
    tester,
  ) async {
    var calls = 0;
    await _open(
      tester,
      MockClient((req) async {
        if (req.method == 'POST') {
          calls++;
          if (calls == 1) {
            return http.Response(jsonEncode({'detail': 'Server sibuk.'}), 500);
          }
          throw http.ClientException('putus');
        }
        return http.Response(jsonEncode(_options), 200);
      }),
    );
    await tester.enterText(find.byType(TextField).first, 'Ganti LCD');
    await tester.tap(find.text('Pilih perangkat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pixel 6'));
    await tester.pumpAndSettle();

    await _save(tester);
    expect(find.text('Server sibuk.'), findsOneWidget);

    await _save(tester);
    expect(find.text('Gagal menyimpan catatan. Coba lagi.'), findsOneWidget);
  });

  testWidgets('mode ubah memakai PATCH dan isian lama', (tester) async {
    String? method;
    await _open(
      tester,
      MockClient((req) async {
        if (req.method == 'PATCH') {
          method = req.method;
          return http.Response(jsonEncode(_log(title: 'Ganti LCD baru')), 200);
        }
        return http.Response(jsonEncode(_options), 200);
      }),
      existing: RepairLogItem.fromJson(_log()),
    );

    expect(find.text('Ubah catatan'), findsOneWidget);
    expect(find.text('Ganti LCD'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Ganti LCD baru');
    await _save(tester);
    expect(method, 'PATCH');
    expect(find.text('hasil: Ganti LCD baru'), findsOneWidget);
  });

  testWidgets('isian awal dari panduan dan tombol batal', (tester) async {
    Uri? optionsUri;
    await _open(
      tester,
      MockClient((req) async {
        optionsUri = req.url;
        return http.Response(
          jsonEncode({
            ..._options,
            'prefill': {
              'guide': 'ganti-baterai-iphone-12',
              'guide_title': 'Ganti baterai iPhone 12',
              'device': 'iphone-12',
              'device_name': 'iPhone 12',
              'title': 'Perbaikan: Ganti baterai iPhone 12',
              'status': 'in_progress',
            },
          }),
          200,
        );
      }),
      guideSlug: 'ganti-baterai-iphone-12',
    );

    expect(optionsUri!.queryParameters['guide'], 'ganti-baterai-iphone-12');
    expect(find.text('Perbaikan: Ganti baterai iPhone 12'), findsOneWidget);
    expect(find.text('iPhone 12'), findsOneWidget);

    final cancel = find.text('Batal');
    await tester.ensureVisible(cancel);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(find.text('hasil: null'), findsOneWidget);
  });

  testWidgets('gagal memuat opsi tetap bisa mengisi form', (tester) async {
    await _open(tester, MockClient((req) async => http.Response('oops', 500)));
    expect(find.text('Catat perbaikan'), findsOneWidget);
    expect(find.text('Pilih perangkat'), findsOneWidget);
  });
}
