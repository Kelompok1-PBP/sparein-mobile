import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/diagnostics/models/symptom.dart';
import 'package:sparein_mobile/modules/diagnostics/services/diagnostics_service.dart';

DiagnosticsService _service(MockClientHandler handler) => DiagnosticsService(
  api: ApiClient(baseUrl: 'http://host', client: MockClient(handler)),
);

void main() {
  test('Symptom membaca kunci snake_case dan memberi nilai default', () {
    final symptom = Symptom.fromJson({
      'id': 1,
      'title': 'HP panas',
      'slug': 'hp-panas',
      'severity_label': 'Ringan',
      'device_name': 'iPhone 11',
      'description': null,
    });
    expect(symptom.severityLabel, 'Ringan');
    expect(symptom.deviceName, 'iPhone 11');
    expect(symptom.description, '');
    expect(symptom.severity, 'medium');
  });

  test(
    'fetchDevices membaca results dan hanya mengirim q yang terisi',
    () async {
      final calls = <Uri>[];
      final service = _service((request) async {
        calls.add(request.url);
        return http.Response(
          '{"count":1,"next":null,"previous":null,"results":['
          '{"name":"iPhone 11","slug":"iphone-11","brand":"Apple",'
          '"category_name":"Ponsel","image_url":"https://img/x.jpg"}]}',
          200,
        );
      });

      final devices = await service.fetchDevices();
      await service.fetchDevices(query: '  iphone ');

      expect(devices.single.categoryName, 'Ponsel');
      expect(devices.single.imageUrl, 'https://img/x.jpg');
      expect(calls[0].toString(), 'http://host/api/v1/devices/');
      expect(calls[1].queryParameters, {'q': 'iphone'});
    },
  );

  test('fetchSymptoms memfilter berdasarkan slug perangkat', () async {
    late Uri called;
    final service = _service((request) async {
      called = request.url;
      return http.Response('[]', 200);
    });

    expect(await service.fetchSymptoms('iphone-11'), isEmpty);
    expect(called.path, '/api/v1/symptoms/');
    expect(called.queryParameters, {'device': 'iphone-11'});
  });

  test('diagnose mengirim parameter symptom berulang', () async {
    late Uri called;
    final service = _service((request) async {
      called = request.url;
      return http.Response(
        '[{"title":"Baterai aus","likelihood":"high",'
        '"likelihood_label":"Tinggi","note":"Umum"}]',
        200,
      );
    });

    final causes = await service.diagnose('iphone-11', [1, 2]);

    expect(called.path, '/api/v1/diagnose/');
    expect(called.queryParametersAll, {
      'device': ['iphone-11'],
      'symptom': ['1', '2'],
    });
    expect(causes.single.likelihoodLabel, 'Tinggi');
  });

  test('status di luar 2xx dilempar sebagai ApiException', () {
    final service = _service((_) async => http.Response('', 404));
    expect(service.fetchSymptoms('x'), throwsA(isA<ApiException>()));
  });

  test('describeError tidak menampilkan body mentah', () {
    expect(
      describeError(const ApiException(404, '/api/v1/symptoms/')),
      'Data yang diminta tidak ditemukan.',
    );
    expect(
      describeError(const ApiException(502, '/')),
      'Server sedang bermasalah (kode 502).',
    );
    expect(describeError(Exception()), 'Tidak dapat terhubung ke server.');
  });
}
