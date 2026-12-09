import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/network/api_client.dart';

void main() {
  test('getJson menggabungkan base url, query, dan decode JSON', () async {
    late Uri called;
    final api = ApiClient(
      baseUrl: 'http://host',
      client: MockClient((request) async {
        called = request.url;
        return http.Response('{"count": 1}', 200);
      }),
    );
    final data = await api.getJson('/api/v1/devices/', query: {'q': 'iphone'});
    expect(called.toString(), 'http://host/api/v1/devices/?q=iphone');
    expect(data['count'], 1);
  });

  test('status di luar 2xx dilempar sebagai ApiException', () async {
    final api = ApiClient(
      baseUrl: 'http://host',
      client: MockClient((_) async => http.Response('', 404)),
    );
    expect(
      () => api.getJson('/api/v1/devices/x/'),
      throwsA(isA<ApiException>()),
    );
  });

  test('tanpa auth atau belum login tidak mengirim Authorization', () async {
    final headers = <Map<String, String>>[];
    final client = MockClient((request) async {
      headers.add(request.headers);
      return http.Response('{}', 200);
    });
    await ApiClient(baseUrl: 'http://host', client: client).getJson('/a/');
    await ApiClient(
      baseUrl: 'http://host',
      client: client,
      auth: AuthState(),
    ).getJson('/a/');
    expect(headers.map((h) => h.containsKey('Authorization')), [false, false]);
  });

  test('postJson mengirim body JSON dan token kalau sudah login', () async {
    late http.Request sent;
    final auth = AuthState()..signIn(token: 'abc', username: 'c');
    final api = ApiClient(
      baseUrl: 'http://host',
      auth: auth,
      client: MockClient((request) async {
        sent = request;
        return http.Response('{"id": 1}', 201);
      }),
    );
    final data = await api.postJson('/api/v1/parts/', {'name': 'Baterai'});
    expect(sent.method, 'POST');
    expect(sent.url.toString(), 'http://host/api/v1/parts/');
    expect(sent.headers['Authorization'], 'Token abc');
    expect(sent.headers['Content-Type'], startsWith('application/json'));
    expect(jsonDecode(sent.body), {'name': 'Baterai'});
    expect(data['id'], 1);
  });

  test('ApiException membawa body error JSON dari DRF', () async {
    final api = ApiClient(
      baseUrl: 'http://host',
      client: MockClient(
        (_) async => http.Response('{"name": ["Wajib diisi."]}', 400),
      ),
    );
    await expectLater(
      api.postJson('/api/v1/parts/', {}),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 400)
            .having((e) => e.body, 'body', {
              'name': ['Wajib diisi.'],
            }),
      ),
    );
  });
}
