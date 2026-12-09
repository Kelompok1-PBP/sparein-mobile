import 'package:sparein_mobile/core/auth/auth_service.dart';
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/diagnostics/models/diagnosis_session.dart';
import 'package:sparein_mobile/modules/diagnostics/models/device_option.dart';
import 'package:sparein_mobile/modules/diagnostics/models/ranked_cause.dart';
import 'package:sparein_mobile/modules/diagnostics/models/symptom.dart';

/// Semua request API modul Diagnostics, dipisah dari screen.
class DiagnosticsService {
  DiagnosticsService({ApiClient? api})
    : _api = api ?? ApiClient(auth: AuthState.instance);

  static const sessionsPath = '/api/v1/diagnosis-sessions/';

  final ApiClient _api;

  /// Status login yang tokennya dipakai untuk simpan dan riwayat.
  AuthState get auth => _api.auth ?? AuthState.instance;

  /// Layanan akun bersama untuk halaman masuk.
  AuthService get authService => AuthService(api: _api, auth: auth);

  /// Buka halaman masuk kalau belum login. `true` kalau sudah atau berhasil.
  Future<bool> ensureSignedIn(
    Future<bool?> Function(AuthService) openSignIn,
  ) async {
    if (auth.isLoggedIn) return true;
    return await openSignIn(authService) == true && auth.isLoggedIn;
  }

  /// Endpoint devices pakai pagination, datanya ada di `results`.
  Future<List<DeviceOption>> fetchDevices({String query = ''}) async {
    final keyword = query.trim();
    final data = await _api.getJson(
      '/api/v1/devices/',
      query: keyword.isEmpty ? null : {'q': keyword},
    );
    final items = (data as Map<String, dynamic>)['results'] as List<dynamic>;
    return items
        .map((item) => DeviceOption.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<Symptom>> fetchSymptoms(String deviceSlug) async {
    final data = await _api.getJson(
      '/api/v1/symptoms/',
      query: {'device': deviceSlug},
    );
    return (data as List<dynamic>)
        .map((item) => Symptom.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// Server cuma ngitung, ga ada yang disimpan.
  Future<List<RankedCause>> diagnose(
    String deviceSlug,
    Iterable<int> symptomIds,
  ) async {
    // Django baca `symptom` pakai getlist, jadi dikirim berulang (?symptom=1&symptom=2)
    final query = Uri(
      queryParameters: {
        'device': deviceSlug,
        'symptom': [for (final id in symptomIds) '$id'],
      },
    ).query;
    final data = await _api.getJson('/api/v1/diagnose/?$query');
    return (data as List<dynamic>)
        .map((item) => RankedCause.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// Simpan hasil diagnosa. Ranking dihitung ulang di server.
  Future<DiagnosisSession> saveSession(
    String deviceSlug,
    Iterable<int> symptomIds,
  ) async {
    final data = await _api.postJson(sessionsPath, {
      'device': deviceSlug,
      'symptoms': [...symptomIds],
    });
    return DiagnosisSession.fromJson(data as Map<String, dynamic>);
  }

  /// Riwayat diagnosa milik akun yang sedang masuk, terbaru dulu.
  Future<List<DiagnosisSession>> fetchSessions() async {
    final data = await _api.getJson(sessionsPath);
    return [
      for (final item in data as List<dynamic>)
        DiagnosisSession.fromJson(item as Map<String, dynamic>),
    ];
  }
}

/// Pesan error buat user. Body mentah ga ditampilin, bisa isinya halaman error Django.
String describeError(Object error) {
  if (error is! ApiException) return 'Tidak dapat terhubung ke server.';
  return switch (error.statusCode) {
    400 => 'Data yang dikirim ditolak server.',
    401 => 'Sesi login tidak valid, silakan login lagi.',
    403 => 'Akun ini tidak punya izin untuk aksi tersebut.',
    404 => 'Data yang diminta tidak ditemukan.',
    >= 500 => 'Server sedang bermasalah (kode ${error.statusCode}).',
    _ => 'Permintaan gagal (kode ${error.statusCode}).',
  };
}
