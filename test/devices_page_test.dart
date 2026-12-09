import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/devices/devices_page.dart';
import 'package:sparein_mobile/modules/devices/devices_service.dart';

const _list =
    '{"count":2,"results":['
    '{"name":"iPhone 12","slug":"iphone-12","brand":"Apple",'
    '"category":"phone","category_name":"Phone","image_url":"",'
    '"summary":"Ponsel Apple 2020.","release_year":2020,'
    '"repairability_score":6},'
    '{"name":"ThinkPad X220","slug":"thinkpad-x220","brand":"Lenovo",'
    '"category":"laptop","category_name":"Laptop","image_url":""}]}';

Widget _page(Future<http.Response> Function(http.Request) handler) =>
    MaterialApp(
      home: DevicesPage(
        service: DevicesService(
          api: ApiClient(baseUrl: 'http://host', client: MockClient(handler)),
        ),
      ),
    );

void main() {
  testWidgets('menampilkan kartu dan chip kategori dari api', (tester) async {
    await tester.pumpWidget(_page((_) async => http.Response(_list, 200)));
    await tester.pumpAndSettle();

    expect(find.text('iPhone 12'), findsOneWidget);
    expect(find.text('Lenovo'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Laptop'), findsOneWidget);
  });

  testWidgets('pencarian dan chip mengirim filter ke api', (tester) async {
    final urls = <Uri>[];
    await tester.pumpWidget(
      _page((req) async {
        urls.add(req.url);
        return http.Response(_list, 200);
      }),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'iphone');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(urls.last.queryParameters, {'q': 'iphone'});

    await tester.tap(find.widgetWithText(FilterChip, 'Phone'));
    await tester.pumpAndSettle();
    expect(urls.last.queryParameters, {'q': 'iphone', 'category': 'phone'});
  });

  testWidgets('hasil kosong menawarkan reset filter', (tester) async {
    await tester.pumpWidget(
      _page(
        (req) async => http.Response(
          req.url.queryParameters.isEmpty ? _list : '{"results":[]}',
          200,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'nokia');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('Perangkat tidak ditemukan.'), findsOneWidget);
    await tester.tap(find.text('Reset filter'));
    await tester.pumpAndSettle();
    expect(find.text('iPhone 12'), findsOneWidget);
  });

  testWidgets('api gagal menampilkan tombol coba lagi', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _page(
        (_) async =>
            ++calls == 1 ? http.Response('', 500) : http.Response(_list, 200),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Gagal memuat perangkat.'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('iPhone 12'), findsOneWidget);
  });

  testWidgets('kartu membuka detail dengan skor dan ringkasan', (tester) async {
    final paths = <String>[];
    await tester.pumpWidget(
      _page((req) async {
        paths.add(req.url.path);
        if (req.url.path.endsWith('iphone-12/')) {
          return http.Response(
            '{"name":"iPhone 12","slug":"iphone-12","brand":"Apple",'
            '"category":"phone","category_name":"Phone","image_url":"",'
            '"summary":"Ponsel Apple 2020.","release_year":2020,'
            '"repairability_score":6}',
            200,
          );
        }
        return http.Response(_list, 200);
      }),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('iPhone 12'));
    await tester.pumpAndSettle();

    expect(paths.last, '/api/v1/devices/iphone-12/');
    expect(find.text('Tahun rilis: 2020'), findsOneWidget);
    expect(find.text('6 / 10'), findsOneWidget);
    expect(find.text('Ponsel Apple 2020.'), findsOneWidget);
  });

  testWidgets('device tanpa skor ditandai belum dinilai', (tester) async {
    await tester.pumpWidget(
      _page(
        (req) async => http.Response(
          req.url.path.endsWith('thinkpad-x220/')
              ? '{"name":"ThinkPad X220","slug":"thinkpad-x220"}'
              : _list,
          200,
        ),
      ),
    );
    await tester.pumpAndSettle();
    // kartu sekarang satu kolom, jadi kartu ThinkPad perlu digulir dulu
    await tester.scrollUntilVisible(
      find.text('ThinkPad X220'),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.ensureVisible(find.text('ThinkPad X220'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ThinkPad X220'));
    await tester.pumpAndSettle();

    expect(find.text('Belum dinilai'), findsOneWidget);
  });
}
