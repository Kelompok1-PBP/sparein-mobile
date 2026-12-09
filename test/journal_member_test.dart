import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/modules/journal/journal_page.dart';
import 'package:sparein_mobile/modules/journal/journal_service.dart';
import 'package:sparein_mobile/modules/journal/journal_widgets.dart';

Map<String, dynamic> _log(int id, String title, String status) => {
  'id': id,
  'title': title,
  'status': status,
  'status_label': status,
  'cost_spent': 100000,
  'notes': '',
  'repaired_at': '2026-12-01',
  'device': 'iphone-11',
  'device_name': 'iPhone 11',
  'guide': null,
  'guide_title': null,
  'impact': status == 'succeeded'
      ? {'waste_avoided_kg': 0.2, 'cost_avoided': 3400000}
      : null,
};

/// Backend jurnal palsu yang menyimpan status catatan di memori.
class _Journal {
  final logs = <Map<String, dynamic>>[
    for (var i = 1; i <= 13; i++)
      _log(i, 'Catatan $i', i == 1 ? 'succeeded' : 'planned'),
  ];
  final requests = <String>[];
  bool failStatus = false;
  bool failDelete = false;
  bool failList = false;

  Map<String, int> get counts => {
    for (final s in ['planned', 'in_progress', 'succeeded', 'failed'])
      s: logs.where((l) => l['status'] == s).length,
  };

  Map<String, dynamic> get summary => {
    'summary': {
      'repairs': counts['succeeded'],
      'waste_avoided_kg': 0.2,
      'cost_avoided': 3400000,
    },
    'site': {'repairs': 9, 'waste_avoided_kg': 2.0, 'cost_avoided': 1},
    'by_status': counts,
  };

  Future<http.Response> handle(http.Request req) async {
    final path = req.url.path;
    requests.add('${req.method} ${req.url}');
    if (path == '/api/v1/journal/summary/') {
      return http.Response(jsonEncode(summary), 200);
    }
    if (path == '/api/v1/journal/options/') {
      return http.Response(
        '{"devices":[{"slug":"iphone-11","name":"iPhone 11"}],'
        '"guides":[],"prefill":null}',
        200,
      );
    }
    final match = RegExp(r'^/api/v1/journal/(\d+)/(status/)?$')
        .firstMatch(path);
    if (match != null) {
      final id = int.parse(match.group(1)!);
      final log = logs.firstWhere((l) => l['id'] == id);
      if (match.group(2) != null) {
        if (failStatus) return http.Response('{}', 500);
        log['status'] = (jsonDecode(req.body) as Map)['status'];
        return http.Response(
          jsonEncode({
            'log': log,
            'summary': summary['summary'],
            'by_status': counts,
          }),
          200,
        );
      }
      if (req.method == 'DELETE') {
        if (failDelete) return http.Response('{}', 500);
        logs.remove(log);
        return http.Response('', 204);
      }
      if (req.method == 'PATCH') {
        log['title'] = (jsonDecode(req.body) as Map)['title'];
        return http.Response(jsonEncode(log), 200);
      }
      return http.Response(jsonEncode(log), 200);
    }
    if (req.method == 'POST') {
      final created = _log(99, 'Catatan baru', 'succeeded');
      logs.insert(0, created);
      return http.Response(jsonEncode(created), 201);
    }
    if (failList) return http.Response('{}', 500);
    final status = req.url.queryParameters['status'] ?? '';
    final page = int.parse(req.url.queryParameters['page'] ?? '1');
    final filtered = [
      for (final l in logs)
        if (status.isEmpty || l['status'] == status) l,
    ];
    final slice = filtered.skip((page - 1) * 12).take(12).toList();
    return http.Response(
      jsonEncode({
        'count': filtered.length,
        'next': page * 12 < filtered.length ? 'next' : null,
        'previous': page > 1 ? 'prev' : null,
        'results': slice,
      }),
      200,
    );
  }
}

Future<_Journal> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(900, 6000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final backend = _Journal();
  await tester.pumpWidget(
    MaterialApp(
      home: JournalPage(
        service: JournalService(
          baseUrl: 'http://host',
          client: MockClient(backend.handle),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return backend;
}

Future<void> _cardMenu(WidgetTester tester, String title, String item) async {
  final card = find.ancestor(
    of: find.text(title),
    matching: find.byType(JournalLogCard),
  );
  await tester.tap(
    find.descendant(of: card.first, matching: find.byTooltip('Menu catatan')),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

/// Tutup snackbar yang masih tampil supaya pesan berikutnya langsung muncul.
Future<void> _clearSnack(WidgetTester tester) async {
  ScaffoldMessenger.of(tester.element(find.byType(JournalPage)))
      .clearSnackBars();
  await tester.pumpAndSettle();
}

Future<void> _tapTab(WidgetTester tester, String label) async {
  final tab = find.textContaining(label);
  await tester.ensureVisible(tab);
  await tester.pumpAndSettle();
  await tester.tap(tab);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('filter status, halaman berikutnya, dan penjelasan dampak', (
    tester,
  ) async {
    final backend = await _open(tester);
    expect(find.text('Halaman 1 dari 2'), findsOneWidget);

    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Halaman 2 dari 2'), findsOneWidget);
    await tester.tap(find.text('Sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.text('Halaman 1 dari 2'), findsOneWidget);

    await _tapTab(tester, 'Berhasil (1)');
    expect(find.text('Catatan 1'), findsOneWidget);
    expect(find.text('Catatan 2'), findsNothing);

    await _tapTab(tester, 'Gagal (0)');
    expect(find.text('Belum ada catatan dengan status ini.'), findsOneWidget);

    backend.failList = true;
    await _tapTab(tester, 'Semua (');
    expect(find.text('Gagal memuat daftar catatan.'), findsOneWidget);

    await tester.tap(find.text('Gimana dampak dihitung?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dampak dihitung otomatis'), findsOneWidget);
  });

  testWidgets('ubah status dari menu kartu, termasuk saat gagal', (
    tester,
  ) async {
    final backend = await _open(tester);
    await _tapTab(tester, 'Direncanakan (');

    await _cardMenu(tester, 'Catatan 2', 'Ubah status');
    await tester.tap(find.text('Sedang dikerjakan').last);
    await tester.pumpAndSettle();
    expect(find.text('Status diubah jadi Sedang dikerjakan.'), findsOneWidget);
    expect(find.text('Catatan 2'), findsNothing);

    await _clearSnack(tester);
    backend.failStatus = true;
    await _cardMenu(tester, 'Catatan 3', 'Ubah status');
    await tester.tap(find.text('Berhasil').last);
    await tester.pumpAndSettle();
    expect(find.text('Status gagal diubah. Coba lagi.'), findsOneWidget);
  });

  testWidgets('hapus catatan: batal, berhasil, dan gagal', (tester) async {
    final backend = await _open(tester);

    await _cardMenu(tester, 'Catatan 2', 'Hapus');
    expect(find.text('Hapus catatan ini?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(backend.logs, hasLength(13));

    await _cardMenu(tester, 'Catatan 2', 'Hapus');
    await tester.tap(find.text('Ya, hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Catatan dihapus.'), findsOneWidget);
    expect(backend.logs, hasLength(12));

    await _clearSnack(tester);
    backend.failDelete = true;
    await _cardMenu(tester, 'Catatan 3', 'Hapus');
    await tester.tap(find.text('Ya, hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Gagal menghapus catatan.'), findsOneWidget);
  });

  testWidgets('ubah lewat form dan tambah catatan baru', (tester) async {
    await _open(tester);

    await _cardMenu(tester, 'Catatan 2', 'Edit');
    expect(find.text('Ubah catatan'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Catatan 2 baru');
    final save = find.text('Simpan catatan');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Catatan tersimpan.'), findsOneWidget);
    expect(find.text('Catatan 2 baru'), findsOneWidget);
    await _clearSnack(tester);

    await tester.tap(find.byTooltip('Tambah catatan'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Catatan baru');
    await tester.tap(find.text('Pilih perangkat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('iPhone 11').last);
    await tester.pumpAndSettle();
    final create = find.text('Simpan catatan');
    await tester.ensureVisible(create);
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Catatan tersimpan. Kamu baru saja menyelamatkan 0,2 kg limbah!',
      ),
      findsOneWidget,
    );
    expect(find.text('Catatan baru'), findsOneWidget);
  });

  testWidgets('buka detail lalu kembali memuat ulang', (tester) async {
    final backend = await _open(tester);
    await tester.tap(find.text('Catatan 2'));
    await tester.pumpAndSettle();
    expect(find.text('Detail catatan'), findsOneWidget);
    final before = backend.requests.length;
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(backend.requests.length, before);
  });

  testWidgets('kembali ke tab jurnal memuat ulang catatan', (tester) async {
    final backend = _Journal();
    final service = JournalService(
      baseUrl: 'http://host',
      client: MockClient(backend.handle),
    );
    Widget stack(int index) => MaterialApp(
      home: IndexedStack(
        index: index,
        children: [
          const Text('tab lain'),
          JournalPage(service: service),
        ],
      ),
    );
    await tester.pumpWidget(stack(1));
    await tester.pumpAndSettle();
    final first = backend.requests.length;

    await tester.pumpWidget(stack(0));
    await tester.pumpAndSettle();
    expect(backend.requests.length, first);

    await tester.pumpWidget(stack(1));
    await tester.pumpAndSettle();
    expect(backend.requests.length, greaterThan(first));
  });

  testWidgets('jurnal kosong tidak menampilkan tombol tambah ganda', (
    tester,
  ) async {
    final backend = _Journal()..logs.clear();
    await tester.pumpWidget(
      MaterialApp(
        home: JournalPage(
          service: JournalService(
            baseUrl: 'http://host',
            client: MockClient(backend.handle),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.text('Tambah catatan'), findsOneWidget);
  });
}
