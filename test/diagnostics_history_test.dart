import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/diagnostics/diagnostics_page.dart';
import 'package:sparein_mobile/modules/diagnostics/screens/history_screen.dart';
import 'package:sparein_mobile/modules/diagnostics/services/diagnostics_service.dart';

const _devices =
    '{"count":1,"results":[{"name":"iPhone 11","slug":"iphone-11",'
    '"brand":"Apple","category_name":"Ponsel"}]}';
const _symptoms =
    '[{"id":1,"title":"Baterai boros","slug":"baterai-boros",'
    '"description":"","severity":"medium","severity_label":"Sedang",'
    '"device":"iphone-11","device_name":"iPhone 11"}]';
const _ranking =
    '[{"title":"Baterai sudah aus","likelihood":"high",'
    '"likelihood_label":"Tinggi","note":"Umum"}]';

Map<String, dynamic> _session(int id) => {
  'id': id,
  'device': 'iphone-11',
  'device_name': 'iPhone 11',
  'symptoms': [1],
  'results': [
    {
      'title': 'Baterai sudah aus',
      'likelihood': 'high',
      'likelihood_label': 'Tinggi',
      'note': '',
    },
  ],
  'created_at': '2026-12-09T07:05:00Z',
};

Future<void> _pump(
  WidgetTester tester,
  AuthState auth,
  Future<http.Response> Function(http.Request) handler,
) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: DiagnosticsPage(
        api: ApiClient(
          baseUrl: 'http://localhost',
          auth: auth,
          client: MockClient(handler),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('format waktu riwayat ala Indonesia', () {
    expect(formatSessionTime(DateTime(2026, 12, 9, 7, 5)), '9 Des 2026, 07.05');
  });

  testWidgets('simpan hasil minta masuk dulu, lalu tersimpan', (tester) async {
    final auth = AuthState();
    Map<String, dynamic>? saved;
    await _pump(tester, auth, (req) async {
      switch (req.url.path) {
        case '/api/v1/devices/':
          return http.Response(_devices, 200);
        case '/api/v1/symptoms/':
          return http.Response(_symptoms, 200);
        case '/api/v1/diagnose/':
          return http.Response(_ranking, 200);
        case '/api/v1/auth/token/':
          return http.Response('{"token":"t"}', 200);
        case '/api/v1/diagnosis-sessions/':
          expect(req.headers['Authorization'], 'Token t');
          saved = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(jsonEncode(_session(1)), 201);
      }
      return http.Response('', 404);
    });

    await tester.tap(find.text('iPhone 11'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Baterai boros'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan hasil'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke Sparein'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('login-username')), 'k');
    await tester.enterText(find.byKey(const ValueKey('login-password')), 'p');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(saved, {
      'device': 'iphone-11',
      'symptoms': [1],
    });
    expect(find.text('Hasil diagnosa tersimpan di riwayat.'), findsOneWidget);
  });

  testWidgets('gagal simpan dan batal masuk tidak mengirim apa-apa', (
    tester,
  ) async {
    final auth = AuthState();
    var posts = 0;
    await _pump(tester, auth, (req) async {
      if (req.method == 'POST') {
        posts++;
        return http.Response('{}', 500);
      }
      return switch (req.url.path) {
        '/api/v1/devices/' => http.Response(_devices, 200),
        '/api/v1/symptoms/' => http.Response(_symptoms, 200),
        _ => http.Response(_ranking, 200),
      };
    });
    await tester.tap(find.text('iPhone 11'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Baterai boros'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan hasil'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(posts, 0);

    auth.signIn(token: 't', username: 'k');
    await tester.tap(find.text('Simpan hasil'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Gagal menyimpan.'), findsOneWidget);
  });

  Future<void> pumpHistory(
    WidgetTester tester,
    List<http.Response> responses,
  ) async {
    var i = 0;
    final service = DiagnosticsService(
      api: ApiClient(
        baseUrl: 'http://localhost',
        auth: AuthState()..signIn(token: 't', username: 'k'),
        client: MockClient((_) async {
          return responses[i++];
        }),
      ),
    );
    await tester.pumpWidget(MaterialApp(home: HistoryScreen(service: service)));
    await tester.pumpAndSettle();
  }

  testWidgets('riwayat menampilkan sesi dari server', (tester) async {
    await pumpHistory(tester, [
      http.Response(jsonEncode([_session(1), _session(2)]), 200),
    ]);
    expect(find.text('Baterai sudah aus'), findsNWidgets(2));
    expect(find.textContaining('1 gejala dicentang'), findsNWidgets(2));
  });

  testWidgets('riwayat kosong menampilkan petunjuk', (tester) async {
    await pumpHistory(tester, [http.Response('[]', 200)]);
    expect(find.textContaining('Belum ada diagnosa tersimpan'), findsOneWidget);
  });

  testWidgets('riwayat gagal lalu coba lagi', (tester) async {
    await pumpHistory(tester, [
      http.Response('', 401),
      http.Response(
        jsonEncode([
          {..._session(3), 'results': <Object>[]},
        ]),
        200,
      ),
    ]);
    expect(find.textContaining('Sesi login tidak valid'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(
      find.text('Belum ada penyebab yang cocok saat itu.'),
      findsOneWidget,
    );
  });

  testWidgets('ikon riwayat di halaman diagnosa membuka riwayat', (
    tester,
  ) async {
    final auth = AuthState()..signIn(token: 't', username: 'k');
    await _pump(tester, auth, (req) async {
      if (req.url.path == '/api/v1/devices/') {
        return http.Response(_devices, 200);
      }
      return http.Response('[]', 200);
    });
    await tester.tap(find.byTooltip('Riwayat diagnosa'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Belum ada diagnosa tersimpan'), findsOneWidget);
  });

  testWidgets('riwayat tanpa login membuka halaman masuk', (tester) async {
    await _pump(tester, AuthState(), (req) async {
      return http.Response(_devices, 200);
    });
    await tester.tap(find.byTooltip('Riwayat diagnosa'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke Sparein'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Riwayat diagnosa'), findsNothing);
  });
}
