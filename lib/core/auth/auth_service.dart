import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/network/api_client.dart';

class AuthException implements Exception {
  const AuthException(this.message, {this.fieldErrors = const {}});

  final String message;

  /// Error per kolom dari server, kuncinya `username`, `password`, atau
  /// `confirmation`.
  final Map<String, String> fieldErrors;

  @override
  String toString() => 'AuthException($message)';
}

/// Masuk, daftar, dan keluar lewat endpoint akun Django.
class AuthService {
  AuthService({ApiClient? api, AuthState? auth})
    : auth = auth ?? api?.auth ?? AuthState.instance,
      _api = api ?? ApiClient(auth: auth ?? AuthState.instance);

  static const tokenPath = '/api/v1/auth/token/';
  static const registerPath = '/api/v1/auth/register/';
  static const mePath = '/api/v1/auth/me/';
  static const logoutPath = '/api/v1/auth/logout/';

  /// Host pengembangan yang boleh dipakai tanpa HTTPS.
  static const _localHosts = {'localhost', '127.0.0.1', '10.0.2.2', '::1'};

  final ApiClient _api;
  final AuthState auth;

  void _requireSecure() {
    final base = Uri.parse(_api.baseUrl);
    if (base.scheme != 'https' && !_localHosts.contains(base.host)) {
      throw const AuthException('Gunakan alamat HTTPS Sparein untuk masuk.');
    }
  }

  /// Tukar username dan password dengan token DRF, lalu simpan di [auth].
  Future<void> login(String username, String password) async {
    _requireSecure();
    final Object? data;
    try {
      data = await _api.postJson(tokenPath, {
        'username': username,
        'password': password,
      });
    } on ApiException catch (e) {
      throw AuthException(
        e.statusCode == 400
            ? 'Username atau password salah.'
            : 'Gagal masuk (kode ${e.statusCode}). Coba lagi nanti.',
      );
    }
    final token = _token(data);
    auth.signIn(token: token, username: username);
    await auth.shareCredentials(username, password);
    await refreshRole();
  }

  /// Daftar akun baru dengan aturan yang sama dengan halaman daftar di web,
  /// lalu langsung masuk.
  Future<void> register({
    required String username,
    required String password,
    required String confirmation,
  }) async {
    _requireSecure();
    final Object? data;
    try {
      data = await _api.postJson(registerPath, {
        'username': username,
        'password1': password,
        'password2': confirmation,
      });
    } on ApiException catch (e) {
      final errors = _fieldErrors(e.body);
      throw AuthException(
        errors.isNotEmpty
            ? errors.values.first
            : 'Gagal mendaftar (kode ${e.statusCode}). Coba lagi nanti.',
        fieldErrors: errors,
      );
    }
    final token = _token(data);
    final map = data! as Map<String, dynamic>;
    final name = map['username'];
    final role = map['role'];
    auth.signIn(
      token: token,
      username: name is String && name.isNotEmpty ? name : username,
      role: role is String ? role : null,
    );
    await auth.shareCredentials(username, password);
  }

  /// Ambil peran akun dari server. Diam saja kalau gagal, perannya cuma info.
  Future<void> refreshRole() async {
    if (!auth.isLoggedIn) return;
    try {
      final data = await _api.getJson(mePath);
      final role = data is Map<String, dynamic> ? data['role'] : null;
      if (role is String) auth.updateRole(role);
    } catch (_) {
      // server lama belum punya /me/, cukup tampil tanpa peran
    }
  }

  /// Hapus token di server kalau bisa, lalu keluar di aplikasi.
  Future<void> logout() async {
    if (auth.isLoggedIn) {
      try {
        await _api.postJson(logoutPath, null);
      } catch (_) {
        // respons 204 kosong atau server lama, token lokal tetap dibuang
      }
    }
    auth.signOut();
  }

  static String _token(Object? data) {
    final token = data is Map<String, dynamic> ? data['token'] : null;
    if (token is! String || token.isEmpty) {
      throw const AuthException('Respons server tidak valid. Coba lagi.');
    }
    return token;
  }

  static Map<String, String> _fieldErrors(Object? body) {
    const names = {
      'username': 'username',
      'password1': 'password',
      'password2': 'confirmation',
      'non_field_errors': 'form',
    };
    final errors = <String, String>{};
    if (body is! Map) return errors;
    for (final entry in body.entries) {
      final value = entry.value;
      final message = value is List && value.isNotEmpty
          ? value.first.toString()
          : value is String
          ? value
          : null;
      final key = names[entry.key];
      if (message != null && key != null) errors[key] = message;
    }
    return errors;
  }
}
