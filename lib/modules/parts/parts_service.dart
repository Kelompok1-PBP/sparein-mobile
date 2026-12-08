import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/parts/models/part.dart';
import 'package:sparein_mobile/modules/parts/models/part_draft.dart';

/// Login ditolak sebelum dikirim, misal karena alamat server bukan HTTPS.
class PartsLoginException implements Exception {
  const PartsLoginException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Pemanggilan web service Django REST Framework untuk modul M4 Parts.
class PartsService {
  PartsService({ApiClient? api, AuthState? auth})
    : auth = auth ?? api?.auth ?? AuthState.instance,
      _api = api ?? ApiClient(auth: auth ?? AuthState.instance);

  static const path = '/api/v1/parts/';
  static const devicesPath = '/api/v1/devices/';
  static const tokenPath = '/api/v1/auth/token/';

  /// Host pengembangan yang boleh dipakai login tanpa HTTPS.
  static const _localHosts = {'localhost', '127.0.0.1', '10.0.2.2', '::1'};

  /// Batas halaman `/api/v1/devices/` yang diikuti.
  static const _maxDevicePages = 10;

  final ApiClient _api;

  /// Status login yang tokennya dikirim lewat [ApiClient].
  final AuthState auth;

  /// Daftar suku cadang. Filter yang kosong tidak dikirim.
  Future<List<Part>> fetchParts({String? q, String? category}) async {
    final query = <String, String>{
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      if (category != null && category.isNotEmpty) 'category': category,
    };
    final data = await _get(path, query: query.isEmpty ? null : query);
    // Terima list biasa maupun respons pagination DRF ({"results": [...]}).
    final items = data is Map<String, dynamic> ? data['results'] : data;
    if (items is! List) {
      throw const FormatException('Respons daftar suku cadang tidak valid');
    }
    return items.whereType<Map<String, dynamic>>().map(Part.fromJson).toList();
  }

  /// Detail satu suku cadang berdasarkan slug.
  Future<Part> fetchPart(String slug) async {
    final data = await _get('$path$slug/');
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Respons detail suku cadang tidak valid');
    }
    return Part.fromJson(data);
  }

  /// Tukar username dan password dengan token DRF, lalu simpan di [auth].
  Future<void> login(String username, String password) async {
    final base = Uri.parse(_api.baseUrl);
    if (base.scheme != 'https' && !_localHosts.contains(base.host)) {
      throw const PartsLoginException(
        'Gunakan alamat HTTPS Sparein untuk masuk.',
      );
    }
    final data = await _api.postJson(tokenPath, {
      'username': username,
      'password': password,
    });
    final token = data is Map<String, dynamic> ? data['token'] : null;
    if (token is! String || token.isEmpty) {
      throw const FormatException('Respons login tidak valid');
    }
    auth.signIn(token: token, username: username);
  }

  void logout() => auth.signOut();

  /// Semua perangkat untuk dropdown form, mengikuti `next` pagination DRF.
  Future<List<DeviceOption>> fetchDevices() async {
    final devices = <DeviceOption>[];
    String? next = devicesPath;
    Map<String, String>? query;
    for (var page = 0; next != null && page < _maxDevicePages; page++) {
      final data = await _get(next, query: query);
      final items = data is Map<String, dynamic> ? data['results'] : data;
      if (items is! List) {
        throw const FormatException('Respons daftar perangkat tidak valid');
      }
      devices.addAll(
        items
            .whereType<Map<String, dynamic>>()
            .map(DeviceOption.fromJson)
            .where((device) => device.slug.isNotEmpty),
      );
      final link = data is Map<String, dynamic> ? data['next'] : null;
      if (link is String && link.isNotEmpty) {
        // `next` dari DRF berupa URL lengkap, ApiClient butuh path + query.
        final uri = Uri.parse(link);
        next = uri.path;
        query = uri.queryParameters;
      } else {
        next = null;
      }
    }
    return devices;
  }

  /// Simpan suku cadang baru. Butuh login sebagai Contributor atau Admin.
  Future<Part> createPart(PartDraft draft) async {
    final data = await _api.postJson(path, draft.toJson());
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Respons simpan suku cadang tidak valid');
    }
    return Part.fromJson(data);
  }

  Future<dynamic> _get(String endpoint, {Map<String, String>? query}) async {
    try {
      return await _api.getJson(endpoint, query: query);
    } on ApiException catch (error) {
      // Token ditolak server (misal sudah dihapus): keluar, ulangi sebagai tamu.
      if (error.statusCode != 401 || !auth.isLoggedIn) rethrow;
      auth.signOut();
      return _api.getJson(endpoint, query: query);
    }
  }
}
