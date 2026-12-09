import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sparein_mobile/core/auth/auth_service.dart';
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/parts/models/part.dart';
import 'package:sparein_mobile/modules/parts/models/part_draft.dart';
import 'package:sparein_mobile/modules/parts/part_detail_page.dart';
import 'package:sparein_mobile/modules/parts/parts_page.dart';
import 'package:sparein_mobile/modules/parts/parts_service.dart';
import 'package:sparein_mobile/modules/parts/widgets/parts_widgets.dart';

const _listJson = {
  'count': 2,
  'next': null,
  'previous': null,
  'results': [
    {
      'id': 1,
      'name': 'Baterai iPhone 11',
      'slug': 'baterai-iphone-11',
      'part_number': 'BAT-IP11',
      'category': 'battery',
      'category_label': 'Baterai',
      'image_url': '',
      'source_count': 2,
      'lowest_price': 185000,
      'highest_price': 210000,
    },
    {
      'id': 2,
      'name': 'Layar iPhone 11 LCD',
      'slug': 'layar-iphone-11-lcd',
      'part_number': '',
      'category': 'screen',
      'category_label': 'Layar',
      'image_url': '',
      'source_count': 0,
    },
  ],
};

const _detailJson = {
  'id': 1,
  'name': 'Baterai iPhone 11',
  'slug': 'baterai-iphone-11',
  'part_number': 'BAT-IP11',
  'category': 'battery',
  'category_label': 'Baterai',
  'description': 'Baterai pengganti kapasitas standar 3110 mAh.',
  'image_url': '',
  'source_count': 2,
  'compatibilities': [
    {'device_name': 'iPhone 11', 'device_slug': 'iphone-11', 'note': ''},
  ],
  'sources': [
    {
      'vendor_name': 'Sinar Ponsel',
      'city': 'Depok',
      'price': 185000,
      'currency': 'IDR',
      'url': 'https://example.com/baterai',
      'contact': '0812-0000-0001',
      'last_checked': '2026-10-27',
    },
    {
      'vendor_name': 'Mitra Servis HP',
      'city': 'Jakarta Selatan',
      'price': 210000,
      'currency': 'IDR',
      'url': 'https://example.com/baterai-2',
      'contact': '',
      'last_checked': '2026-10-20',
    },
  ],
};

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

/// Backend palsu untuk alur login dan tambah suku cadang.
class _FakeBackend {
  final requests = <http.Request>[];
  int listCalls = 0;
  FutureOr<http.Response> Function() onCreate = () => _json({
    ..._detailJson,
    'name': 'Baterai Galaxy A52',
    'slug': 'baterai-galaxy-a52',
  }, 201);

  late final client = MockClient((request) async {
    requests.add(request);
    switch ((request.method, request.url.path)) {
      case ('GET', '/api/v1/parts/'):
        listCalls++;
        return _json(_listJson);
      case ('GET', '/api/v1/devices/'):
        return _json({
          'count': 2,
          'next': null,
          'previous': null,
          'results': [
            {'slug': 'iphone-11', 'name': 'iPhone 11'},
            {'slug': 'galaxy-a52', 'name': 'Galaxy A52'},
          ],
        });
      case ('POST', '/api/v1/auth/token/'):
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return body['password'] == 'benar'
            ? _json({'token': 'abc'})
            : _json({
                'non_field_errors': ['Tidak bisa masuk.'],
              }, 400);
      case ('POST', '/api/v1/parts/'):
        return await onCreate();
    }
    return http.Response('', 404);
  });

  List<http.Request> get creates => [
    for (final r in requests)
      if (r.method == 'POST' && r.url.path == '/api/v1/parts/') r,
  ];
}

/// Buka [PartsPage] dengan backend palsu dan [AuthState] baru.
Future<(AuthState, _FakeBackend)> _pumpPartsPage(
  WidgetTester tester, {
  bool loggedIn = false,
}) async {
  final backend = _FakeBackend();
  final auth = AuthState();
  if (loggedIn) auth.signIn(token: 'abc', username: 'kontributor');
  final service = PartsService(
    api: ApiClient(
      baseUrl: 'http://localhost',
      client: backend.client,
      auth: auth,
    ),
  );
  await tester.pumpWidget(MaterialApp(home: PartsPage(service: service)));
  await tester.pumpAndSettle();
  return (auth, backend);
}

/// Kolom form berdasarkan `ValueKey`, karena labelnya ada di luar kolom.
Finder _field(String key) => find.byKey(ValueKey(key));

Future<void> _openForm(WidgetTester tester) async {
  await tester.tap(find.text('Tambah'));
  await tester.pumpAndSettle();
}

Future<void> _pick(WidgetTester tester, String key, String item) async {
  final field = _field(key);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

Future<void> _fillRequired(WidgetTester tester) async {
  await tester.enterText(_field('part-name'), 'Baterai Galaxy A52');
  await _pick(tester, 'part-category', 'Baterai');
  await _pick(tester, 'part-device', 'Galaxy A52');
}

/// Tombol simpan ada di akhir form, jadi digulir dulu.
Future<void> _save(WidgetTester tester) async {
  final save = find.widgetWithText(FilledButton, 'Simpan suku cadang');
  await tester.ensureVisible(save);
  await tester.pumpAndSettle();
  await tester.tap(save);
  await tester.pumpAndSettle();
}

/// Buka [PartDetailPage] langsung dengan respons detail [json].
Future<void> _pumpDetail(
  WidgetTester tester, {
  Map<String, Object?> json = _detailJson,
}) async {
  final service = PartsService(
    api: ApiClient(
      baseUrl: 'http://host',
      client: MockClient((_) async => _json(json)),
    ),
  );
  await tester.pumpWidget(
    MaterialApp(
      home: PartDetailPage(
        slug: 'baterai-iphone-11',
        title: 'Baterai iPhone 11',
        service: service,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Gulir halaman detail sampai [finder] kelihatan. Gambar persegi di atas
/// mendorong isi lain ke bawah layar test.
Future<void> _scrollDetailTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find
        .descendant(
          of: find.byType(PartDetailPage),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

/// Catat teks yang disalin ke clipboard selama test.
List<String> _captureClipboard(WidgetTester tester) {
  final copied = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') {
      copied.add((call.arguments as Map)['text'] as String);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return copied;
}

/// Service dengan MockClient. [calls] mencatat setiap URL yang dipanggil.
PartsService _service(List<Uri> calls, {bool Function()? fail}) {
  return PartsService(
    api: ApiClient(
      baseUrl: 'http://host',
      client: MockClient((request) async {
        calls.add(request.url);
        if (fail?.call() ?? false) return http.Response('', 500);
        final body = switch (request.url.path) {
          '/api/v1/parts/' => _listJson,
          '/api/v1/parts/baterai-iphone-11/' => _detailJson,
          _ => null,
        };
        if (body == null) return http.Response('', 404);
        return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
      }),
    ),
  );
}

void main() {
  group('Part.fromJson', () {
    test('item visitor tanpa harga tetap terbaca', () {
      final part = Part.fromJson({
        'id': 3,
        'name': 'Kabel USB-C 1 m',
        'slug': 'kabel-usb-c-1-m',
        'category': 'cable',
        'source_count': 2,
        'sources': [
          {
            'vendor_name': 'Pusat Aksesori Cell',
            'city': 'Surabaya',
            'url': 'https://example.com',
            'last_checked': '2026-10-27',
          },
        ],
      });
      expect(part.categoryLabel, 'Kabel'); // fallback dari partCategories
      expect(part.partNumber, '');
      expect(part.lowestPrice, isNull);
      expect(part.sources.single.price, isNull);
      expect(part.sources.single.contact, isNull);
      expect(part.sources.single.lastChecked, DateTime(2026, 10, 27));
    });

    test('item member membawa harga dan kecocokan perangkat', () {
      final part = Part.fromJson(_detailJson);
      expect(part.lowestPrice, isNull); // detail tidak wajib kirim agregat
      expect(part.sources.map((s) => s.price), [185000, 210000]);
      expect(part.compatibilities.single.deviceName, 'iPhone 11');
    });
  });

  test('formatRupiah memakai titik sebagai pemisah ribuan', () {
    expect(formatRupiah(185000), 'Rp185.000');
    expect(formatRupiah(1150000), 'Rp1.150.000');
    expect(formatRupiah(500), 'Rp500');
  });

  test('daysAgo', () {
    final now = DateTime(2026, 11, 20, 15);
    expect(daysAgo(DateTime(2026, 11, 20), now: now), 'Hari ini');
    expect(daysAgo(DateTime(2026, 11, 19), now: now), 'Kemarin');
    expect(daysAgo(DateTime(2026, 10, 27), now: now), '24 hari lalu');
  });

  test('fetchParts menerima list biasa tanpa pagination', () async {
    final service = PartsService(
      api: ApiClient(
        baseUrl: 'http://host',
        client: MockClient(
          (_) async => http.Response(jsonEncode(_listJson['results']), 200),
        ),
      ),
    );
    final parts = await service.fetchParts();
    expect(parts.map((p) => p.slug), [
      'baterai-iphone-11',
      'layar-iphone-11-lcd',
    ]);
  });

  testWidgets('daftar tampil, tap kartu membuka detail, back kembali', (
    tester,
  ) async {
    final calls = <Uri>[];
    await tester.pumpWidget(
      MaterialApp(home: PartsPage(service: _service(calls))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ada 2 suku cadang'), findsOneWidget);
    expect(find.text('Mulai Rp185.000'), findsOneWidget);
    // kartu sekarang lebih tinggi (gambar besar), jadi kartu kedua perlu digulir
    final list = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(
      find.text('Harga belum tersedia'),
      200,
      scrollable: list.last,
    );
    expect(find.text('Harga belum tersedia'), findsOneWidget);

    await tester.ensureVisible(find.text('Baterai iPhone 11'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Baterai iPhone 11'));
    await tester.pumpAndSettle();

    expect(calls.last.path, '/api/v1/parts/baterai-iphone-11/');
    // urutan dari atas ke bawah, karena isi di atas lepas saat digulir jauh
    final summary = find.text('Kisaran Rp185.000 sampai Rp210.000 dari 2 toko');
    await _scrollDetailTo(tester, summary);
    expect(summary, findsOneWidget);
    await _scrollDetailTo(tester, find.text('iPhone 11'));
    expect(find.text('iPhone 11'), findsOneWidget);
    await _scrollDetailTo(tester, find.text('Tempat beli'));
    expect(find.text('Tempat beli'), findsOneWidget);
    await _scrollDetailTo(tester, find.text('Sinar Ponsel'));
    expect(find.text('Sinar Ponsel'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    // balik ke daftar di posisi gulir yang sama
    expect(find.text('Baterai iPhone 11'), findsOneWidget);
  });

  testWidgets('kartu daftar: tamu diajak masuk untuk lihat harga', (
    tester,
  ) async {
    final service = PartsService(
      api: ApiClient(
        baseUrl: 'http://host',
        client: MockClient(
          (_) async => _json({
            'results': [
              {
                'id': 1,
                'name': 'Baterai iPhone 11',
                'slug': 'baterai-iphone-11',
                'category': 'battery',
                'category_label': 'Baterai',
                'source_count': 2,
              },
            ],
          }),
        ),
      ),
    );
    await tester.pumpWidget(MaterialApp(home: PartsPage(service: service)));
    await tester.pumpAndSettle();

    expect(find.text('Masuk untuk lihat harga'), findsOneWidget);
    expect(find.textContaining('Mulai'), findsNothing);
  });

  group('detail suku cadang', () {
    testWidgets('kunjungi toko gagal: tautan disalin dan ada pesan', (
      tester,
    ) async {
      final copied = _captureClipboard(tester);
      // Platform menjawab false: tidak ada aplikasi yang bisa membuka tautan.
      final launched = <Object?>[];
      const launcher = MethodChannel('plugins.flutter.io/url_launcher');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(launcher, (call) async {
        launched.add((call.arguments as Map)['url']);
        return false;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));
      await _pumpDetail(tester);

      final visit = find.widgetWithText(OutlinedButton, 'Kunjungi toko');
      await _scrollDetailTo(tester, visit);
      await tester.tap(visit.first);
      await tester.pumpAndSettle();

      expect(launched, ['https://example.com/baterai']);
      expect(copied, ['https://example.com/baterai']);
      expect(
        find.text('Tidak bisa membuka toko. Tautan disalin.'),
        findsOneWidget,
      );
    });

    testWidgets('ketuk nomor part menyalinnya', (tester) async {
      final copied = _captureClipboard(tester);
      await _pumpDetail(tester);

      final number = find.text('Nomor part: BAT-IP11');
      await _scrollDetailTo(tester, number);
      expect(find.byTooltip('Salin nomor part'), findsNothing);
      await tester.tap(number);
      await tester.pumpAndSettle();

      expect(copied, ['BAT-IP11']);
      expect(find.text('Nomor part disalin'), findsOneWidget);
    });

    testWidgets('tamu melihat ajakan masuk di posisi harga', (tester) async {
      await _pumpDetail(
        tester,
        json: {
          ..._detailJson,
          'sources': [
            {
              'vendor_name': 'Sinar Ponsel',
              'city': 'Depok',
              'url': 'https://example.com/baterai',
              'last_checked': '2026-10-27',
            },
          ],
        },
      );

      final summary = find.text('Harga dan kontak penjual cuma buat member.');
      await _scrollDetailTo(tester, summary);
      expect(summary, findsOneWidget);
      await _scrollDetailTo(tester, find.text('Masuk untuk lihat harga'));
      expect(find.text('Masuk untuk lihat harga'), findsOneWidget);
      expect(find.text('Rp185.000'), findsNothing);
      expect(find.textContaining('Kontak:'), findsNothing);
    });
  });

  testWidgets('pencarian dan chip kategori dikirim sebagai query', (
    tester,
  ) async {
    final calls = <Uri>[];
    await tester.pumpWidget(
      MaterialApp(home: PartsPage(service: _service(calls))),
    );
    await tester.pumpAndSettle();
    expect(calls.single.query, isEmpty);

    await tester.enterText(find.byType(TextField), 'baterai');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(calls.last.queryParameters, {'q': 'baterai'});

    await tester.tap(find.widgetWithText(FilterChip, 'Layar'));
    await tester.pumpAndSettle();
    expect(calls.last.queryParameters, {'q': 'baterai', 'category': 'screen'});

    // Tap chip yang sama lagi untuk membatalkan filter kategori.
    await tester.tap(find.widgetWithText(FilterChip, 'Layar'));
    await tester.pumpAndSettle();
    expect(calls.last.queryParameters, {'q': 'baterai'});
  });

  testWidgets('error menampilkan tombol coba lagi yang memuat ulang', (
    tester,
  ) async {
    var failing = true;
    final calls = <Uri>[];
    await tester.pumpWidget(
      MaterialApp(
        home: PartsPage(service: _service(calls, fail: () => failing)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Gagal memuat suku cadang'), findsOneWidget);

    failing = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Ada 2 suku cadang'), findsOneWidget);
    expect(calls, hasLength(2));
  });

  testWidgets('halaman masuk: judul di isi halaman, kolom wajib diisi', (
    tester,
  ) async {
    await _pumpPartsPage(tester);
    await tester.tap(find.byTooltip('Masuk'));
    await tester.pumpAndSettle();

    // AppBar tanpa judul, judul pindah ke isi halaman
    final appBar = tester.widget<AppBar>(find.byType(AppBar).last);
    expect(appBar.title, isNull);
    expect(find.text('Masuk ke Sparein'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Username wajib diisi.'), findsOneWidget);
    expect(find.text('Password wajib diisi.'), findsOneWidget);
    expect(find.byType(DangerNote), findsNothing);
  });

  group('PartsService auth', () {
    test(
      'login ke server http non-lokal ditolak sebelum kirim password',
      () async {
        var called = false;
        final service = PartsService(
          api: ApiClient(
            baseUrl: 'http://sparein.example',
            auth: AuthState(),
            client: MockClient((_) async {
              called = true;
              return http.Response('{}', 200);
            }),
          ),
        );
        await expectLater(
          service.login('a', 'b'),
          throwsA(isA<AuthException>()),
        );
        expect(called, isFalse);
      },
    );

    test('token ditolak server: keluar lalu muat ulang sebagai tamu', () async {
      final auth = AuthState()..signIn(token: 'lama', username: 'm');
      final sent = <String?>[];
      final service = PartsService(
        api: ApiClient(
          baseUrl: 'http://localhost',
          auth: auth,
          client: MockClient((request) async {
            sent.add(request.headers['Authorization']);
            return request.headers.containsKey('Authorization')
                ? _json({'detail': 'Token tidak valid.'}, 401)
                : _json(_listJson);
          }),
        ),
      );
      expect(await service.fetchParts(), hasLength(2));
      expect(auth.isLoggedIn, isFalse);
      expect(sent, ['Token lama', null]);
    });

    test('fetchDevices mengikuti halaman next', () async {
      final service = PartsService(
        api: ApiClient(
          baseUrl: 'http://localhost',
          auth: AuthState(),
          client: MockClient((request) async {
            final page2 = request.url.queryParameters['page'] == '2';
            return _json({
              'next': page2
                  ? null
                  : 'http://10.0.2.2:8000/api/v1/devices/?page=2',
              'results': [
                {'slug': page2 ? 'b' : 'a', 'name': page2 ? 'B' : 'A'},
              ],
            });
          }),
        ),
      );
      final devices = await service.fetchDevices();
      expect(devices.map((d) => d.slug), ['a', 'b']);
    });
  });

  group('PartDraft', () {
    test('toJson tanpa toko mengirim sources kosong', () {
      const draft = PartDraft(
        name: 'Kabel',
        category: 'cable',
        deviceSlug: 'iphone-11',
      );
      expect(draft.toJson()['sources'], isEmpty);
      expect(draft.toJson()['compatibilities'], [
        {'device': 'iphone-11', 'note': ''},
      ]);
    });

    test('partFieldErrors memetakan error DRF ke kolom form', () {
      final errors = partFieldErrors({
        'name': ['Isian ini tidak boleh kosong.'],
        'compatibilities': ['Pilih minimal satu perangkat.'],
        'sources': {
          '0': {
            'url': ['Link toko harus pakai https://.'],
            'price': ['Harga minimal Rp 1.'],
          },
        },
        'detail': 'Butuh akun Contributor.',
      });
      expect(errors, {
        'name': 'Isian ini tidak boleh kosong.',
        'device': 'Pilih minimal satu perangkat.',
        'url': 'Link toko harus pakai https://.',
        'price': 'Harga minimal Rp 1.',
        'form': 'Butuh akun Contributor.',
      });
      // DRF lama mengirim daftar baris berupa list.
      expect(
        partFieldErrors({
          'compatibilities': [
            {
              'device': ['Perangkat tidak ditemukan.'],
            },
          ],
        }),
        {'device': 'Perangkat tidak ditemukan.'},
      );
    });
  });

  group('tambah suku cadang', () {
    testWidgets('tamu diminta masuk, password salah lalu benar', (
      tester,
    ) async {
      final (auth, _) = await _pumpPartsPage(tester);
      await _openForm(tester);
      expect(find.text('Masuk ke Sparein'), findsOneWidget);

      final username = find.byKey(const ValueKey('login-username'));
      final password = find.byKey(const ValueKey('login-password'));
      await tester.enterText(username, 'kontributor');
      await tester.enterText(password, 'salah');
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Username atau password salah.'), findsOneWidget);
      expect(auth.isLoggedIn, isFalse);
      // pesan gagal tampil di kotak merah, bukan snackbar
      expect(
        find.descendant(
          of: find.byType(DangerNote),
          matching: find.text('Username atau password salah.'),
        ),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsNothing);

      await tester.enterText(password, 'benar');
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(auth.token, 'abc');
      expect(find.text('Tambah suku cadang'), findsOneWidget);
    });

    testWidgets('validasi lokal mencegah request', (tester) async {
      final (_, backend) = await _pumpPartsPage(tester, loggedIn: true);
      await _openForm(tester);
      await _save(tester);
      expect(find.text('Nama wajib diisi.'), findsOneWidget);
      expect(find.text('Pilih kategori.'), findsOneWidget);
      expect(find.text('Pilih perangkat.'), findsOneWidget);
      // Toko kosong semua: kolom toko tidak wajib.
      expect(find.text('Kota wajib diisi.'), findsNothing);

      await tester.enterText(_field('source-vendor'), 'Toko Contoh');
      await tester.enterText(_field('source-price'), '0');
      await tester.enterText(_field('source-url'), 'http://toko.example');
      await _save(tester);
      expect(find.text('Kota wajib diisi.'), findsOneWidget);
      expect(find.text('Harga minimal Rp 1.'), findsOneWidget);
      expect(find.text('Link toko harus pakai https://.'), findsOneWidget);
      expect(backend.creates, isEmpty);
    });

    testWidgets('simpan mengirim JSON + token lalu daftar dimuat ulang', (
      tester,
    ) async {
      final (_, backend) = await _pumpPartsPage(tester, loggedIn: true);
      await _openForm(tester);
      await _fillRequired(tester);
      await tester.enterText(_field('source-vendor'), 'Toko Contoh');
      await tester.enterText(_field('source-city'), 'Depok');
      await tester.enterText(_field('source-price'), '185000');
      await tester.enterText(_field('source-url'), 'https://toko.example/b');
      final listCalls = backend.listCalls;
      await _save(tester);

      final post = backend.creates.single;
      expect(post.headers['Authorization'], 'Token abc');
      expect(jsonDecode(post.body), {
        'name': 'Baterai Galaxy A52',
        'part_number': '',
        'category': 'battery',
        'description': '',
        'image_url': '',
        'compatibilities': [
          {'device': 'galaxy-a52', 'note': ''},
        ],
        'sources': [
          {
            'vendor_name': 'Toko Contoh',
            'city': 'Depok',
            'price': 185000,
            'url': 'https://toko.example/b',
            'contact': '',
          },
        ],
      });
      expect(find.text('Tambah suku cadang'), findsNothing);
      expect(find.text('Baterai Galaxy A52 tersimpan.'), findsOneWidget);
      expect(backend.listCalls, listCalls + 1);
    });

    testWidgets('error 400 dari server tampil di kolomnya', (tester) async {
      final (_, backend) = await _pumpPartsPage(tester, loggedIn: true);
      backend.onCreate = () => _json({
        'name': ['Nama ini ditolak server.'],
        'compatibilities': {
          '0': {
            'device': ['Perangkat tidak ditemukan.'],
          },
        },
      }, 400);
      await _openForm(tester);
      await _fillRequired(tester);
      await _save(tester);

      expect(find.text('Nama ini ditolak server.'), findsOneWidget);
      expect(find.text('Perangkat tidak ditemukan.'), findsOneWidget);
      expect(find.text('Tambah suku cadang'), findsOneWidget);
    });

    testWidgets('403 menjelaskan butuh akun Contributor', (tester) async {
      final (_, backend) = await _pumpPartsPage(tester, loggedIn: true);
      backend.onCreate = () =>
          _json({'detail': 'Butuh akun Contributor.'}, 403);
      await _openForm(tester);
      await _fillRequired(tester);
      await _save(tester);

      expect(find.text('Butuh akun Contributor'), findsOneWidget);
      await tester.tap(find.text('Mengerti'));
      await tester.pumpAndSettle();
      expect(find.text('Tambah suku cadang'), findsOneWidget);
    });

    testWidgets('batal menutup form tanpa kirim dan tanpa muat ulang', (
      tester,
    ) async {
      final (_, backend) = await _pumpPartsPage(tester, loggedIn: true);
      await _openForm(tester);
      await _fillRequired(tester);
      final listCalls = backend.listCalls;

      final cancel = find.widgetWithText(OutlinedButton, 'Batal');
      await tester.ensureVisible(cancel);
      await tester.pumpAndSettle();
      await tester.tap(cancel);
      await tester.pumpAndSettle();

      expect(find.text('Tambah suku cadang'), findsNothing);
      expect(backend.creates, isEmpty);
      expect(backend.listCalls, listCalls);
    });

    testWidgets('selama menyimpan ada spinner dan tidak terkirim dua kali', (
      tester,
    ) async {
      final (_, backend) = await _pumpPartsPage(tester, loggedIn: true);
      final response = Completer<http.Response>();
      backend.onCreate = () => response.future;
      await _openForm(tester);
      await _fillRequired(tester);

      final save = find.widgetWithText(FilledButton, 'Simpan suku cadang');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pump();
      expect(
        find.descendant(
          of: find.byType(FilledButton),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      // ketukan kedua diserap selama request berjalan
      await tester.tap(find.byType(FilledButton), warnIfMissed: false);
      await tester.pump();
      expect(backend.creates, hasLength(1));

      response.complete(
        _json({
          ..._detailJson,
          'name': 'Baterai Galaxy A52',
          'slug': 'baterai-galaxy-a52',
        }, 201),
      );
      await tester.pumpAndSettle();
      expect(backend.creates, hasLength(1));
      expect(find.text('Baterai Galaxy A52 tersimpan.'), findsOneWidget);
    });
  });
}
