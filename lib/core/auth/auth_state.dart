import 'package:flutter/foundation.dart';

/// Dipanggil setelah masuk atau daftar berhasil, misalnya untuk ikut membuka
/// sesi web modul Panduan dengan akun yang sama.
typedef CredentialHook = Future<void> Function(
  String username,
  String password,
);

/// Status login token DRF (Tutorial 10), dipakai bersama semua modul.
///
/// Token cuma disimpan di memori, jadi hilang saat aplikasi ditutup.
/// Password tidak pernah disimpan, hanya diteruskan sekali ke [CredentialHook].
class AuthState extends ChangeNotifier {
  AuthState();

  /// Dipakai bersama oleh halaman yang butuh login. Test sebaiknya membuat
  /// [AuthState] baru supaya tidak saling memengaruhi.
  static final AuthState instance = AuthState();

  String? _token;
  String? _username;
  String? _role;
  final _hooks = <CredentialHook>{};

  String? get token => _token;
  String? get username => _username;

  /// `member`, `contributor`, atau `admin`. Null kalau belum diketahui.
  String? get role => _role;
  bool get isLoggedIn => _token != null;

  void signIn({required String token, required String username, String? role}) {
    _token = token;
    _username = username;
    _role = role;
    notifyListeners();
  }

  void updateRole(String? role) {
    if (_token == null || role == _role) return;
    _role = role;
    notifyListeners();
  }

  void signOut() {
    if (_token == null) return;
    _token = null;
    _username = null;
    _role = null;
    notifyListeners();
  }

  void addCredentialHook(CredentialHook hook) => _hooks.add(hook);

  void removeCredentialHook(CredentialHook hook) => _hooks.remove(hook);

  /// Teruskan akun yang baru dipakai masuk ke semua hook. Kegagalan satu hook
  /// tidak membatalkan login token yang sudah berhasil.
  Future<void> shareCredentials(String username, String password) async {
    for (final hook in [..._hooks]) {
      try {
        await hook(username, password);
      } catch (_) {
        // modul terkait akan meminta login lagi kalau sesinya memang perlu
      }
    }
  }
}
