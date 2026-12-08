import 'package:flutter/foundation.dart';

/// Status login token DRF (Tutorial 10).
///
/// Token cuma disimpan di memori, jadi hilang saat aplikasi ditutup.
class AuthState extends ChangeNotifier {
  AuthState();

  /// Dipakai bersama oleh halaman yang butuh login. Test sebaiknya membuat
  /// [AuthState] baru supaya tidak saling memengaruhi.
  static final AuthState instance = AuthState();

  String? _token;
  String? _username;

  String? get token => _token;
  String? get username => _username;
  bool get isLoggedIn => _token != null;

  void signIn({required String token, required String username}) {
    _token = token;
    _username = username;
    notifyListeners();
  }

  void signOut() {
    if (_token == null) return;
    _token = null;
    _username = null;
    notifyListeners();
  }
}
