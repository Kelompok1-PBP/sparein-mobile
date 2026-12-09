import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/config/api_config.dart';
import 'package:sparein_mobile/modules/journal/journal_models.dart';

class JournalApiException implements Exception {
  const JournalApiException(
    this.statusCode,
    this.path, {
    this.message = 'Terjadi kesalahan saat menghubungi server.',
    this.fieldErrors = const {},
  });

  final int statusCode;
  final String path;
  final String message;
  final Map<String, String> fieldErrors;

  @override
  String toString() => 'JournalApiException($statusCode, $path, $message)';
}

class JournalService {
  JournalService({
    http.Client? client,
    this.baseUrl = ApiConfig.baseUrl,
    this._headersProvider,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;
  final Map<String, String> Function()? _headersProvider;

  Map<String, String> _headers({bool jsonBody = false}) {
    final headers = <String, String>{'Accept': 'application/json'};
    if (jsonBody) {
      headers['Content-Type'] = 'application/json';
    }
    if (_headersProvider != null) {
      headers.addAll(_headersProvider());
    } else {
      // tanpa provider khusus, pakai token dari menu akun biar sama kayak Parts
      final token = AuthState.instance.token;
      if (token != null) headers['Authorization'] = 'Token $token';
    }
    return headers;
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$baseUrl$path');
    if (query == null || query.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: query);
  }

  dynamic _decodeOrThrow(http.Response response, String path) {
    final text = response.bodyBytes.isEmpty
        ? ''
        : utf8.decode(response.bodyBytes, allowMalformed: true);
    dynamic body;
    if (text.isNotEmpty) {
      try {
        body = jsonDecode(text);
      } catch (_) {
        body = null;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    final fieldErrors = <String, String>{};
    var message = 'Permintaan gagal (${response.statusCode}).';

    if (body is Map<String, dynamic>) {
      if (body['error'] is String) {
        message = body['error'] as String;
      } else if (body['detail'] is String) {
        message = body['detail'] as String;
      } else {
        for (final entry in body.entries) {
          final val = entry.value;
          if (val is List && val.isNotEmpty) {
            fieldErrors[entry.key] = val.first.toString();
          } else if (val is String && val.isNotEmpty) {
            fieldErrors[entry.key] = val;
          }
        }
        if (fieldErrors.isNotEmpty) {
          message = fieldErrors.values.first;
        }
      }
    } else if (response.statusCode == 403) {
      message = 'Akses ditolak. Silakan masuk terlebih dahulu.';
    } else if (response.statusCode == 404) {
      message = 'Catatan tidak ditemukan.';
    }

    throw JournalApiException(
      response.statusCode,
      path,
      message: message,
      fieldErrors: fieldErrors,
    );
  }

  Future<JournalSummary> fetchSummary() async {
    const path = '/api/v1/journal/summary/';
    final response = await _client.get(_uri(path), headers: _headers());
    final data = _decodeOrThrow(response, path) as Map<String, dynamic>;
    return JournalSummary.fromJson(data);
  }

  Future<PaginatedLogs> fetchLogs({String status = '', int page = 1}) async {
    const path = '/api/v1/journal/';
    final query = <String, String>{
      if (status.isNotEmpty) 'status': status,
      if (page > 1) 'page': '$page',
    };
    final response = await _client.get(_uri(path, query), headers: _headers());
    final data = _decodeOrThrow(response, path) as Map<String, dynamic>;
    return PaginatedLogs.fromJson(data);
  }

  Future<RepairLogItem> fetchLogDetail(int id) async {
    final path = '/api/v1/journal/$id/';
    final response = await _client.get(_uri(path), headers: _headers());
    final data = _decodeOrThrow(response, path) as Map<String, dynamic>;
    return RepairLogItem.fromJson(data);
  }

  Future<JournalOptions> fetchOptions({String? guideSlug}) async {
    const path = '/api/v1/journal/options/';
    final query = <String, String>{
      if (guideSlug != null && guideSlug.isNotEmpty) 'guide': guideSlug,
    };
    final response = await _client.get(_uri(path, query), headers: _headers());
    final data = _decodeOrThrow(response, path) as Map<String, dynamic>;
    return JournalOptions.fromJson(data);
  }

  Future<RepairLogItem> createLog(RepairLogInput input) async {
    const path = '/api/v1/journal/';
    final response = await _client.post(
      _uri(path),
      headers: _headers(jsonBody: true),
      body: jsonEncode(input.toJson()),
    );
    final data = _decodeOrThrow(response, path) as Map<String, dynamic>;
    return RepairLogItem.fromJson(data);
  }

  Future<RepairLogItem> updateLog(int id, RepairLogInput input) async {
    final path = '/api/v1/journal/$id/';
    final response = await _client.patch(
      _uri(path),
      headers: _headers(jsonBody: true),
      body: jsonEncode(input.toJson()),
    );
    final data = _decodeOrThrow(response, path) as Map<String, dynamic>;
    return RepairLogItem.fromJson(data);
  }

  Future<void> deleteLog(int id) async {
    final path = '/api/v1/journal/$id/';
    final response = await _client.delete(_uri(path), headers: _headers());
    _decodeOrThrow(response, path);
  }

  Future<StatusUpdateResult> updateStatus(int id, RepairStatus status) async {
    final path = '/api/v1/journal/$id/status/';
    final response = await _client.post(
      _uri(path),
      headers: _headers(jsonBody: true),
      body: jsonEncode({'status': status.value}),
    );
    final data = _decodeOrThrow(response, path) as Map<String, dynamic>;
    return StatusUpdateResult.fromJson(data);
  }
}
