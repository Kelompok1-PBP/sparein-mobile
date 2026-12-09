import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/devices/devices_service.dart';

DevicesService _service(Future<http.Response> Function(http.Request) h) =>
    DevicesService(
      api: ApiClient(baseUrl: 'http://host', client: MockClient(h)),
    );

const _iphone =
    '{"name":"iPhone 12","slug":"iphone-12","brand":"Apple",'
    '"category":"phone","category_name":"Phone","release_year":2020,'
    '"image_url":"","summary":"Ponsel Apple 2020.","repairability_score":6}';

void main() {
  test(
    'fetchDevices membaca results dan hanya mengirim filter terisi',
    () async {
      late Uri uri;
      final devices = await _service((req) async {
        uri = req.url;
        return http.Response('{"count":1,"results":[$_iphone]}', 200);
      }).fetchDevices(q: ' iphone ', category: '', brand: null);

      expect(uri.path, '/api/v1/devices/');
      expect(uri.queryParameters, {'q': 'iphone'});
      expect(devices.single.name, 'iPhone 12');
      expect(devices.single.releaseYear, 2020);
      expect(devices.single.repairabilityScore, 6);
    },
  );

  test('fetchDevice memanggil endpoint detail by slug', () async {
    late Uri uri;
    final device = await _service((req) async {
      uri = req.url;
      return http.Response(_iphone, 200);
    }).fetchDevice('iphone-12');

    expect(uri.path, '/api/v1/devices/iphone-12/');
    expect(device.categoryName, 'Phone');
  });

  test('respons bukan list dianggap tidak valid', () {
    expect(
      _service((_) async => http.Response('{"detail":"x"}', 200))
          .fetchDevices(),
      throwsFormatException,
    );
  });
}
