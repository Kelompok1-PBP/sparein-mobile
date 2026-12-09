import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/diagnostics/diagnostics_page.dart';
import 'package:sparein_mobile/modules/diagnostics/screens/symptom_detail_screen.dart';

const _devices =
    '{"count":1,"next":null,"previous":null,"results":['
    '{"name":"iPhone 11","slug":"iphone-11","brand":"Apple",'
    '"category_name":"Ponsel"}]}';

const _symptoms =
    '[{"id":1,"title":"Baterai boros","slug":"baterai-boros",'
    '"description":"","severity":"medium","severity_label":"Sedang",'
    '"device":"iphone-11","device_name":"iPhone 11"},'
    '{"id":2,"title":"HP panas","slug":"hp-panas",'
    '"description":"Panas saat dicas","severity":"low",'
    '"severity_label":"Ringan","device":"iphone-11","device_name":"iPhone 11"}]';

const _ranking =
    '[{"title":"Baterai sudah aus","likelihood":"high",'
    '"likelihood_label":"Tinggi","note":"Umum"}]';

/// Backend palsu, balasannya sesuai path.
MockClient _backend({String devices = _devices, List<Uri>? calls}) =>
    MockClient((request) async {
      calls?.add(request.url);
      return switch (request.url.path) {
        '/api/v1/devices/' => http.Response(devices, 200),
        '/api/v1/symptoms/' => http.Response(_symptoms, 200),
        '/api/v1/diagnose/' => http.Response(_ranking, 200),
        _ => http.Response('', 404),
      };
    });

Widget _app(http.Client client) => MaterialApp(
  home: DiagnosticsPage(
    api: ApiClient(baseUrl: 'http://host', client: client),
  ),
);

void main() {
  testWidgets('menampilkan daftar perangkat dari api', (tester) async {
    await tester.pumpWidget(_app(_backend()));
    await tester.pumpAndSettle();

    expect(find.text('iPhone 11'), findsOneWidget);
    expect(find.text('Apple'), findsOneWidget);
  });

  testWidgets('pencarian mengirim q ke api', (tester) async {
    final calls = <Uri>[];
    await tester.pumpWidget(_app(_backend(calls: calls)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'iphone');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(calls.last.queryParameters, {'q': 'iphone'});
  });

  testWidgets('daftar kosong menampilkan pesan', (tester) async {
    await tester.pumpWidget(
      _app(_backend(devices: '{"count":0,"results":[]}')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Perangkat tidak ditemukan.'), findsOneWidget);
  });

  testWidgets('error menampilkan pesan dan tombol coba lagi', (tester) async {
    var fail = true;
    final client = MockClient((request) async {
      if (fail) return http.Response('<html>Traceback</html>', 500);
      return http.Response(_devices, 200);
    });
    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();

    expect(find.textContaining('Server sedang bermasalah'), findsOneWidget);
    expect(find.textContaining('Traceback'), findsNothing);

    fail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('iPhone 11'), findsOneWidget);
  });

  testWidgets('centang gejala menampilkan kemungkinan penyebab', (
    tester,
  ) async {
    final calls = <Uri>[];
    await tester.pumpWidget(_app(_backend(calls: calls)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('iPhone 11'));
    await tester.pumpAndSettle();
    expect(find.text('Baterai boros'), findsOneWidget);
    expect(
      find.text(
        'Centang minimal satu gejala untuk melihat kemungkinan penyebab.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Baterai boros'));
    await tester.pumpAndSettle();

    expect(calls.last.queryParametersAll['symptom'], ['1']);
    expect(find.text('Baterai sudah aus'), findsOneWidget);
    expect(find.text('Kemungkinan tinggi'), findsOneWidget);
  });

  testWidgets('tombol info membuka detail gejala', (tester) async {
    await tester.pumpWidget(_app(_backend()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('iPhone 11'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Detail gejala').last);
    await tester.pumpAndSettle();

    expect(find.byType(SymptomDetailScreen), findsOneWidget);
    expect(find.text('Panas saat dicas'), findsOneWidget);
    expect(find.text('Kembali ke diagnosa'), findsOneWidget);
  });
}
