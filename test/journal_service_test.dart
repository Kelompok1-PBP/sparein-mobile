import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/modules/journal/journal_models.dart';
import 'package:sparein_mobile/modules/journal/journal_service.dart';

void main() {
  test('fetchSummary membedakan respons visitor dan member', () async {
    final visitorService = JournalService(
      baseUrl: 'http://host',
      client: MockClient(
        (_) async => http.Response(
          '{"summary":null,"site":{"repairs":3,"waste_avoided_kg":1.5,"cost_avoided":5000000},"by_status":null}',
          200,
        ),
      ),
    );
    final visitor = await visitorService.fetchSummary();
    expect(visitor.isVisitor, isTrue);
    expect(visitor.site.repairs, 3);

    final memberService = JournalService(
      baseUrl: 'http://host',
      client: MockClient(
        (_) async => http.Response(
          '{"summary":{"repairs":1,"waste_avoided_kg":0.2,"cost_avoided":2500000},'
          '"site":{"repairs":3,"waste_avoided_kg":1.5,"cost_avoided":5000000},'
          '"by_status":{"planned":1,"in_progress":0,"succeeded":1,"failed":0}}',
          200,
        ),
      ),
    );
    final member = await memberService.fetchSummary();
    expect(member.isVisitor, isFalse);
    expect(member.totalLogs, 2);
    expect(member.summary!.costAvoided, 2500000);
  });

  test('token dari menu akun ikut terkirim kalau sudah masuk', () async {
    final headers = <Map<String, String>>[];
    final service = JournalService(
      baseUrl: 'http://host',
      client: MockClient((req) async {
        headers.add(req.headers);
        return http.Response(
          '{"summary":null,"site":{"repairs":0,"waste_avoided_kg":0,"cost_avoided":0},"by_status":null}',
          200,
        );
      }),
    );
    addTearDown(AuthState.instance.signOut);

    await service.fetchSummary();
    expect(headers.last.containsKey('Authorization'), isFalse);

    AuthState.instance.signIn(token: 'abc', username: 'kevin');
    await service.fetchSummary();
    expect(headers.last['Authorization'], 'Token abc');
  });

  test('fetchLogs mengirim query status dan page dengan benar', () async {
    late Uri called;
    final service = JournalService(
      baseUrl: 'http://host',
      client: MockClient((req) async {
        called = req.url;
        return http.Response(
          '{"count":1,"next":null,"previous":null,"results":[{"id":7,"title":"Ganti baterai",'
          '"status":"succeeded","status_label":"Berhasil","cost_spent":210000,"notes":"",'
          '"repaired_at":"2026-09-20","device":"iphone-12","device_name":"iPhone 12",'
          '"guide":null,"guide_title":null,"impact":{"waste_avoided_kg":0.2,"cost_avoided":2790000},'
          '"impact_basis":"Phone","impact_computed_at":"2026-09-20T10:00:00Z"}]}',
          200,
        );
      }),
    );

    final page = await service.fetchLogs(status: 'succeeded', page: 2);
    expect(
      called.toString(),
      'http://host/api/v1/journal/?status=succeeded&page=2',
    );
    expect(page.results.single.title, 'Ganti baterai');
    expect(page.results.single.impactBasis, 'Phone');
  });

  test('createLog memetakan error validasi 400 dari server', () async {
    final service = JournalService(
      baseUrl: 'http://host',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'title': ['Judul wajib diisi.'],
          }),
          400,
        ),
      ),
    );

    expect(
      () => service.createLog(
        RepairLogInput(
          title: '',
          status: RepairStatus.planned,
          repairedAt: DateTime(2026, 10, 1),
          costSpent: 0,
          device: 'iphone-12',
        ),
      ),
      throwsA(
        isA<JournalApiException>().having(
          (e) => e.fieldErrors['title'],
          'fieldErrors.title',
          'Judul wajib diisi.',
        ),
      ),
    );
  });
}
