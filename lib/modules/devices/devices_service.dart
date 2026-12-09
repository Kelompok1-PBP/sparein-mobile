import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/devices/models/device.dart';

/// Pemanggilan web service Django REST Framework untuk modul M1 Devices.
class DevicesService {
  DevicesService({ApiClient? api}) : _api = api ?? ApiClient();

  static const path = '/api/v1/devices/';

  final ApiClient _api;

  /// Satu halaman katalog (60 device). Filter yang kosong tidak dikirim.
  Future<List<Device>> fetchDevices({
    String? q,
    String? category,
    String? brand,
  }) async {
    final query = <String, String>{
      for (final e in {'q': q, 'category': category, 'brand': brand}.entries)
        if (e.value != null && e.value!.trim().isNotEmpty)
          e.key: e.value!.trim(),
    };
    final data = await _api.getJson(path, query: query.isEmpty ? null : query);
    // Endpoint pakai pagination DRF, tapi list biasa juga diterima.
    final items = data is Map<String, dynamic> ? data['results'] : data;
    if (items is! List) {
      throw const FormatException('Respons daftar perangkat tidak valid');
    }
    return items
        .whereType<Map<String, dynamic>>()
        .map(Device.fromJson)
        .toList();
  }

  /// Detail satu device berdasarkan slug.
  Future<Device> fetchDevice(String slug) async {
    final data = await _api.getJson('$path$slug/');
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Respons detail perangkat tidak valid');
    }
    return Device.fromJson(data);
  }
}
