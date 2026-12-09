import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/modules/guides/guide_editor_page.dart';
import 'package:sparein_mobile/modules/guides/guide_session.dart';

const _base = 'https://sparein.test';

const _editorHtml = '''
<form><select name="device">
  <option value="">Pilih</option>
  <option value="7">iPhone 11</option>
  <option value="9">Pixel 6</option>
</select></form>''';

/// Server Django palsu: login mengembalikan cookie sesi, create menerima JSON.
class _FakeDjango {
  final requests = <http.Request>[];
  int createStatus = 201;
  int editorStatus = 200;
  String editorBody = _editorHtml;
  bool loginOk = true;

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    final path = request.url.path;
    if (path == '/accounts/login/' && request.method == 'GET') {
      return http.Response(
        '',
        200,
        headers: {'set-cookie': 'csrftoken=abc; Path=/'},
      );
    }
    if (path == '/accounts/login/') {
      return http.Response(
        '',
        loginOk ? 302 : 200,
        headers: loginOk ? {'set-cookie': 'sessionid=xyz; Path=/'} : {},
      );
    }
    if (path == '/accounts/logout/') {
      return http.Response(
        '',
        302,
        headers: {'set-cookie': 'sessionid=; max-age=0; Path=/'},
      );
    }
    if (path == '/guides/create/' && request.method == 'GET') {
      return http.Response(editorBody, editorStatus);
    }
    if (path == '/guides/create/') {
      return http.Response('{"id": 42}', createStatus);
    }
    if (path == '/guides/ganti-baterai/') {
      return http.Response('''
<div class="guide-detail__side">
  <ul class="guide-tools"><li> Obeng </li><li>Spudger</li></ul>
  <a href="/parts/?device=iphone-11">Suku cadang</a>
</div>''', 200);
    }
    if (path == '/guides/tanpa-sisi/') return http.Response('<p></p>', 200);
    return http.Response('', 404);
  }
}

GuideSession _session(_FakeDjango server, {String base = _base}) =>
    GuideSession(MockClient(server.handle), baseUrl: base);

void main() {
  group('GuideSession', () {
    test(
      'masuk menyimpan cookie dan mengirim CSRF, keluar membuangnya',
      () async {
        final server = _FakeDjango();
        final session = _session(server);
        expect(session.signedIn, isFalse);
        expect(session.bookmarkAccount, isNull);

        await session.signIn('kevin', 'rahasia');

        expect(session.signedIn, isTrue);
        expect(session.bookmarkAccount, '$_base/kevin');
        final post = server.requests[1];
        expect(post.headers['X-CSRFToken'], 'abc');
        expect(post.bodyFields['csrfmiddlewaretoken'], 'abc');
        expect(post.bodyFields['username'], 'kevin');

        await session.signOut();
        expect(session.signedIn, isFalse);
        session.close();
      },
    );

    test('masuk gagal dan alamat http non-lokal ditolak', () async {
      final server = _FakeDjango()..loginOk = false;
      await expectLater(
        _session(server).signIn('a', 'b'),
        throwsA(isA<GuideRequestError>()),
      );
      final plain = _session(_FakeDjango(), base: 'http://sparein.test');
      await expectLater(
        plain.signIn('a', 'b'),
        throwsA(
          isA<GuideRequestError>().having(
            (e) => e.message,
            'message',
            contains('HTTPS'),
          ),
        ),
      );
      await _session(
        _FakeDjango(),
        base: 'http://10.0.2.2:8000',
      ).signIn('a', 'b');
    });

    test('request ke server lain ditolak', () async {
      final session = _session(_FakeDjango());
      await expectLater(
        session.get(Uri.parse('https://lain.test/')),
        throwsA(isA<GuideRequestError>()),
      );
    });

    test('perangkat formulir dibaca dari select Django', () async {
      final server = _FakeDjango();
      final session = _session(server);
      expect(await session.loadEditorDevices(), [
        (id: 7, name: 'iPhone 11'),
        (id: 9, name: 'Pixel 6'),
      ]);

      server.editorBody = '<select name="device"></select>';
      await expectLater(
        session.loadEditorDevices(),
        throwsA(isA<GuideRequestError>()),
      );
      server.editorStatus = 403;
      await expectLater(
        session.loadEditorDevices(),
        throwsA(
          isA<GuideRequestError>().having(
            (e) => e.message,
            'message',
            contains('kontributor'),
          ),
        ),
      );
      server.editorStatus = 500;
      await expectLater(
        session.loadEditorDevices(),
        throwsA(isA<GuideRequestError>()),
      );
    });

    test('simpan panduan butuh sesi, lalu mengembalikan id', () async {
      final server = _FakeDjango();
      final session = _session(server);
      expect(
        () => session.createGuide({'title': 'x'}),
        throwsA(isA<GuideRequestError>()),
      );
      await session.signIn('kevin', 'rahasia');
      expect(await session.createGuide({'title': 'x'}), 42);

      server.createStatus = 400;
      await expectLater(
        session.createGuide({'title': 'x'}),
        throwsA(
          isA<GuideRequestError>().having(
            (e) => e.message,
            'message',
            contains('menolak'),
          ),
        ),
      );
    });

    test('info web panduan: alat dan tautan suku cadang', () async {
      final session = _session(_FakeDjango());
      final info = await session.loadWebInfo('/guides/ganti-baterai/');
      expect(info!.tools, ['Obeng', 'Spudger']);
      expect(info.partsPath, '/parts/?device=iphone-11');
      expect(await session.loadWebInfo(null), isNull);
      expect(await session.loadWebInfo('//jahat.test/guides/'), isNull);
      expect(await session.loadWebInfo('/parts/'), isNull);
      expect(await session.loadWebInfo('/guides/tanpa-sisi/'), isNull);
      expect(await session.loadWebInfo('/guides/hilang/'), isNull);
    });
  });

  group('GuideEditorPage', () {
    Future<_FakeDjango> open(WidgetTester tester, {bool signIn = true}) async {
      tester.view.physicalSize = const Size(900, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final server = _FakeDjango();
      final session = _session(server);
      if (signIn) await tester.runAsync(() => session.signIn('k', 'p'));
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  final id = await Navigator.of(context).push<int>(
                    MaterialPageRoute(
                      builder: (_) => GuideEditorPage(session: session),
                    ),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text('id $id')));
                  }
                },
                child: const Text('tulis'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('tulis'));
      await tester.pumpAndSettle();
      return server;
    }

    Future<void> fill(WidgetTester tester) async {
      Future<void> type(String label, String value) async {
        await tester.enterText(
          find.widgetWithText(TextFormField, label).first,
          value,
        );
      }

      await type('Judul panduan', 'Ganti baterai');
      await tester.tap(
        find.widgetWithText(DropdownButtonFormField<int>, 'Perangkat'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('iPhone 11').last);
      await tester.pumpAndSettle();
      await type('Ringkasan', 'Langkah singkat.');
      await tester.tap(find.text('Tingkat kesulitan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mudah').last);
      await tester.pumpAndSettle();
      await type('Perkiraan waktu', '30');
      await type('Judul langkah', 'Buka casing');
      await type('Penjelasan', 'Lepas dua sekrup.');
    }

    testWidgets('validasi, tambah langkah dan peringatan, lalu simpan', (
      tester,
    ) async {
      final server = await open(tester);
      expect(find.text('Tulis panduan'), findsOneWidget);

      await tester.tap(find.text('Simpan panduan'));
      await tester.pumpAndSettle();
      expect(
        find.text('Periksa kolom yang ditandai sebelum menyimpan.'),
        findsOneWidget,
      );

      await fill(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'URL gambar (opsional)'),
        'bukan-url',
      );
      await tester.tap(find.text('Simpan panduan'));
      await tester.pumpAndSettle();
      expect(find.text('Gunakan URL gambar yang valid.'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'URL gambar (opsional)'),
        'https://img.test/a.jpg',
      );

      await tester.tap(find.text('Tambah langkah'));
      await tester.pumpAndSettle();
      expect(find.text('Langkah 2'), findsOneWidget);
      await tester.tap(find.byTooltip('Pindahkan langkah ke bawah').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Pindahkan langkah ke atas').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Hapus langkah').last);
      await tester.pumpAndSettle();
      expect(find.text('Langkah 2'), findsNothing);

      await tester.tap(find.text('Tambah peringatan'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Pesan'),
        'Cabut baterai dulu.',
      );
      await tester.tap(find.text('Hapus peringatan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tambah peringatan'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Pesan'),
        'Cabut baterai dulu.',
      );
      await tester.tap(find.text('Terbitkan sekarang'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan panduan'));
      await tester.pumpAndSettle();
      expect(find.text('id 42'), findsOneWidget);
      final body = server.requests.last.bodyFields;
      expect(body['title'], 'Ganti baterai');
      expect(body['device'], '7');
      expect(body['difficulty'], 'Easy');
      expect(body['published'], 'on');
      expect(body['steps-0-image_url'], 'https://img.test/a.jpg');
      expect(body['warnings-0-message'], 'Cabut baterai dulu.');
    });

    testWidgets('penolakan server tampil di form', (tester) async {
      final server = await open(tester);
      server.createStatus = 400;
      await fill(tester);
      await tester.tap(find.text('Simpan panduan'));
      await tester.pumpAndSettle();
      expect(
        find.text('Django menolak isian. Periksa data dan coba lagi.'),
        findsOneWidget,
      );

      server.createStatus = 500;
      await tester.tap(find.text('Simpan panduan'));
      await tester.pumpAndSettle();
      expect(
        find.text('Sparein tidak dapat memuat permintaan ini.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('id null'), findsOneWidget);
    });

    testWidgets('sesi berakhir saat simpan', (tester) async {
      await open(tester, signIn: false);
      await fill(tester);
      await tester.tap(find.text('Simpan panduan'));
      await tester.pumpAndSettle();
      expect(
        find.text('Sesi berakhir. Masuk kembali untuk melanjutkan.'),
        findsOneWidget,
      );
    });

    testWidgets('gagal memuat perangkat lalu coba lagi', (tester) async {
      tester.view.physicalSize = const Size(900, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final server = _FakeDjango()..editorStatus = 403;
      await tester.pumpWidget(
        MaterialApp(home: GuideEditorPage(session: _session(server))),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Formulir ini tersedia untuk kontributor dan admin.'),
        findsOneWidget,
      );
      server.editorStatus = 200;
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('1. Info dasar'), findsOneWidget);
    });
  });
}
