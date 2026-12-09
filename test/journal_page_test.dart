import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sparein_mobile/modules/journal/journal_models.dart';
import 'package:sparein_mobile/modules/journal/journal_page.dart';
import 'package:sparein_mobile/modules/journal/journal_service.dart';

Widget _buildPage(MockClient client) {
  return MaterialApp(
    home: JournalPage(
      service: JournalService(baseUrl: 'http://host', client: client),
    ),
  );
}

void main() {
  testWidgets('visitor melihat counter situs dan ajakan masuk', (tester) async {
    await tester.pumpWidget(
      _buildPage(
        MockClient((req) async {
          if (req.url.path == '/api/v1/journal/summary/') {
            return http.Response(
              '{"summary":null,"site":{"repairs":4,"waste_avoided_kg":1.2,"cost_avoided":3500000},"by_status":null}',
              200,
            );
          }
          return http.Response('', 403);
        }),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Jurnal Perbaikan'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('1,2 kg'), findsOneWidget);
    expect(find.text('Rp 3,5 juta'), findsOneWidget);
    expect(find.text('Catat perbaikanmu sendiri'), findsOneWidget);
  });

  testWidgets(
    'member melihat tile pribadi, daftar catatan, detail, dan tandai berhasil',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      var currentStatus = 'planned';

      final client = MockClient((req) async {
        if (req.url.path == '/api/v1/journal/summary/') {
          return http.Response(
            jsonEncode({
              'summary': {
                'repairs': currentStatus == 'succeeded' ? 1 : 0,
                'waste_avoided_kg': currentStatus == 'succeeded' ? 0.2 : 0.0,
                'cost_avoided': currentStatus == 'succeeded' ? 2500000 : 0,
              },
              'site': {
                'repairs': 1,
                'waste_avoided_kg': 0.2,
                'cost_avoided': 2500000,
              },
              'by_status': {
                'planned': currentStatus == 'planned' ? 1 : 0,
                'in_progress': 0,
                'succeeded': currentStatus == 'succeeded' ? 1 : 0,
                'failed': 0,
              },
            }),
            200,
          );
        }
        if (req.url.path == '/api/v1/journal/') {
          return http.Response(
            jsonEncode({
              'count': 1,
              'next': null,
              'previous': null,
              'results': [
                {
                  'id': 10,
                  'title': 'Ganti baterai iPhone',
                  'status': currentStatus,
                  'status_label': currentStatus == 'succeeded'
                      ? 'Berhasil'
                      : 'Direncanakan',
                  'cost_spent': 500000,
                  'notes': 'Catatan uji',
                  'repaired_at': '2026-09-20',
                  'device': 'iphone-12',
                  'device_name': 'iPhone 12',
                  'guide': null,
                  'guide_title': null,
                  'impact': currentStatus == 'succeeded'
                      ? {'waste_avoided_kg': 0.2, 'cost_avoided': 2500000}
                      : null,
                  'impact_basis': currentStatus == 'succeeded' ? 'Phone' : null,
                  'impact_computed_at': currentStatus == 'succeeded'
                      ? '2026-09-20T12:00:00Z'
                      : null,
                },
              ],
            }),
            200,
          );
        }
        if (req.url.path == '/api/v1/journal/10/') {
          return http.Response(
            jsonEncode({
              'id': 10,
              'title': 'Ganti baterai iPhone',
              'status': currentStatus,
              'status_label': currentStatus == 'succeeded'
                  ? 'Berhasil'
                  : 'Direncanakan',
              'cost_spent': 500000,
              'notes': 'Catatan uji',
              'repaired_at': '2026-09-20',
              'device': 'iphone-12',
              'device_name': 'iPhone 12',
              'guide': null,
              'guide_title': null,
              'impact': null,
              'impact_basis': null,
              'impact_computed_at': null,
            }),
            200,
          );
        }
        if (req.url.path == '/api/v1/journal/10/status/' &&
            req.method == 'POST') {
          currentStatus = 'succeeded';
          return http.Response(
            jsonEncode({
              'log': {
                'id': 10,
                'title': 'Ganti baterai iPhone',
                'status': 'succeeded',
                'status_label': 'Berhasil',
                'cost_spent': 500000,
                'notes': 'Catatan uji',
                'repaired_at': '2026-09-20',
                'device': 'iphone-12',
                'device_name': 'iPhone 12',
                'guide': null,
                'guide_title': null,
                'impact': {'waste_avoided_kg': 0.2, 'cost_avoided': 2500000},
                'impact_basis': 'Phone',
                'impact_computed_at': '2026-09-20T12:00:00Z',
              },
              'summary': {
                'repairs': 1,
                'waste_avoided_kg': 0.2,
                'cost_avoided': 2500000,
              },
              'by_status': {
                'planned': 0,
                'in_progress': 0,
                'succeeded': 1,
                'failed': 0,
              },
            }),
            200,
          );
        }
        return http.Response('', 404);
      });

      await tester.pumpWidget(_buildPage(client));
      await tester.pumpAndSettle();

      expect(find.text('Ganti baterai iPhone'), findsOneWidget);
      expect(find.text('iPhone 12 · Tanpa panduan'), findsOneWidget);
      expect(find.text('Rp 500.000'), findsOneWidget);
      expect(find.text('Semua (1)'), findsOneWidget);

      await tester.tap(find.text('Ganti baterai iPhone'));
      await tester.pumpAndSettle();

      expect(find.text('Detail catatan'), findsOneWidget);
      expect(find.text('Tandai berhasil'), findsOneWidget);

      await tester.tap(find.text('Tandai berhasil'));
      await tester.pumpAndSettle();

      expect(find.text('Dampak perbaikan ini'), findsOneWidget);
      expect(find.text('Rp 2,5 juta'), findsOneWidget);
      expect(RepairStatus.succeeded.label, 'Berhasil');
    },
  );

  testWidgets('menampilkan pesan dan tombol coba lagi saat api gagal', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildPage(MockClient((_) async => http.Response('', 500))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat jurnal perbaikan.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });
}
