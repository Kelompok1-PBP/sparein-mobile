import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/config/api_config.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.path, {this.body});

  final int statusCode;
  final String path;

  /// Body JSON respons error (misal error per field dari DRF), null kalau
  /// body kosong atau bukan JSON.
  final Object? body;

  @override
  String toString() => 'ApiException($statusCode, $path)';
}

/// Satu pintu untuk memanggil web service Django REST Framework.
class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = ApiConfig.baseUrl, this.auth})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  /// Kalau diisi dan sudah login, tiap request membawa header
  /// `Authorization: Token ...`. Kosong berarti request anonim.
  final AuthState? auth;

  Map<String, String> _headers({bool json = false}) {
    final token = auth?.token;
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Token $token',
    };
  }

  /// GET [path] (misal `/api/v1/devices/`) lalu decode body JSON.
  Future<dynamic> getJson(String path, {Map<String, String>? query}) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final response = await _client.get(uri, headers: _headers());
    return _decode(response, path);
  }

  /// POST [body] sebagai JSON ke [path] lalu decode body respons.
  Future<dynamic> postJson(String path, Object? body) async {
    final response = await _client.post(
      Uri.parse('$baseUrl$path'),
      headers: _headers(json: true),
      body: jsonEncode(body),
    );
    return _decode(response, path);
  }

  dynamic _decode(http.Response response, String path) {
    final text = utf8.decode(response.bodyBytes);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(response.statusCode, path, body: _tryJson(text));
    }
    return jsonDecode(text);
  }

  static Object? _tryJson(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}
