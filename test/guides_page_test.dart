import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/guides/guides_page.dart';

void main() {
  testWidgets('Panduan dimuat ketika tab dibuka dan bisa dicari', (
    tester,
  ) async {
    var requests = 0;
    final api = _api((request) async {
      requests++;
      expect(request.url.path, '/api/guides/');
      return _catalogResponse();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: IndexedStack(
          index: 0,
          children: [
            const Text('Perangkat'),
            GuidesPage(apiClient: api),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(requests, 0);

    await tester.pumpWidget(
      MaterialApp(
        home: IndexedStack(
          index: 1,
          children: [
            const Text('Perangkat'),
            GuidesPage(apiClient: api),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(requests, 1);
    expect(find.text('Pasang kartu SIM'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'mouse');
    await tester.pumpAndSettle();
    expect(find.text('Ganti baterai AA'), findsOneWidget);
    expect(find.text('Pasang kartu SIM'), findsNothing);
    expect(requests, 1);
  });

  testWidgets('detail publik menampilkan peringatan dan langkah sesuai API', (
    tester,
  ) async {
    final api = _api((request) async => _catalogResponse());
    await tester.pumpWidget(MaterialApp(home: GuidesPage(apiClient: api)));
    await tester.pumpAndSettle();
    final cardTitle = find.text('Pasang kartu SIM');
    await tester.scrollUntilVisible(
      cardTitle,
      120,
      scrollable: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(cardTitle);
    await tester.pumpAndSettle();

    expect(find.text('Detail panduan'), findsOneWidget);
    expect(find.text('Matikan perangkat terlebih dahulu.'), findsOneWidget);
    final step = find.text('Buka baki SIM');
    await tester.scrollUntilVisible(step, 120);
    await tester.pumpAndSettle();
    expect(step, findsOneWidget);
    final signInHint = find.textContaining('Masuk untuk membaca');
    await tester.scrollUntilVisible(signInHint, 120);
    await tester.pumpAndSettle();
    expect(signInHint, findsOneWidget);
  });

  testWidgets('daftar dapat dimuat ulang setelah respons gagal', (
    tester,
  ) async {
    var attempts = 0;
    final api = _api((request) async {
      attempts++;
      return attempts == 1 ? http.Response('Gagal', 503) : _catalogResponse();
    });
    await tester.pumpWidget(MaterialApp(home: GuidesPage(apiClient: api)));
    await tester.pumpAndSettle();
    expect(find.text('Panduan gagal dimuat'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Pasang kartu SIM'), findsOneWidget);
    expect(attempts, 2);
  });
}

ApiClient _api(MockClientHandler response) {
  return ApiClient(
    baseUrl: 'https://sparein.example',
    client: MockClient(response),
  );
}

http.Response _catalogResponse() => http.Response(
  jsonEncode({
    'results': [
      {
        'id': 1,
        'title': 'Pasang kartu SIM',
        'summary': 'Ganti kartu SIM pada perangkat.',
        'device': 5,
        'device_name': 'iPhone 12',
        'difficulty': 'Easy',
        'time_required_minutes': 5,
        'warnings': [
          {'level': 'caution', 'message': 'Matikan perangkat terlebih dahulu.'},
        ],
        'steps': [
          {'order': 1, 'title': 'Buka baki SIM', 'image_url': ''},
        ],
      },
      {
        'id': 2,
        'title': 'Ganti baterai AA',
        'summary': 'Baterai untuk perangkat nirkabel.',
        'device': 6,
        'device_name': 'Mouse nirkabel',
        'difficulty': 'Very easy',
        'time_required_minutes': 3,
        'warnings': [],
        'steps': [],
      },
    ],
  }),
  200,
  headers: {'Content-Type': 'application/json; charset=UTF-8'},
);
