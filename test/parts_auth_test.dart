import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/parts/parts_page.dart';
import 'package:sparein_mobile/modules/parts/parts_service.dart';

void main() {
  testWidgets('masuk dari tab lain memuat ulang harga suku cadang', (
    tester,
  ) async {
    final auth = AuthState();
    final tokens = <String?>[];
    final client = MockClient((req) async {
      tokens.add(req.headers['Authorization']);
      final member = req.headers['Authorization'] != null;
      return http.Response(
        jsonEncode({
          'count': 1,
          'results': [
            {
              'id': 1,
              'slug': 'baterai',
              'name': 'Baterai',
              'category': 'battery',
              'category_label': 'Baterai',
              'source_count': 1,
              'lowest_price': member ? 185000 : null,
            },
          ],
        }),
        200,
      );
    });
    await tester.pumpWidget(
      MaterialApp(
        home: PartsPage(
          service: PartsService(
            api: ApiClient(baseUrl: 'http://h', auth: auth, client: client),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Masuk untuk lihat harga'), findsOneWidget);

    auth.signIn(token: 't', username: 'kev');
    await tester.pumpAndSettle();
    expect(tokens.last, 'Token t');
    expect(find.text('Masuk untuk lihat harga'), findsNothing);
    expect(find.textContaining('185.000'), findsOneWidget);

    auth.signOut();
    await tester.pumpAndSettle();
    expect(find.text('Masuk untuk lihat harga'), findsOneWidget);
  });
}
