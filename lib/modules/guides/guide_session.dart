import 'dart:convert';

import 'package:html/parser.dart' as html;
import 'package:http/http.dart' as http;

class GuideRequestError implements Exception {
  const GuideRequestError(this.message);
  final String message;
}

typedef GuideDevice = ({int id, String name});
typedef GuideWebInfo = ({List<String> tools, String? partsPath});

class GuideSession extends http.BaseClient {
  GuideSession(this._client, {required String baseUrl})
    : _base = Uri.parse(baseUrl);

  final Uri _base;
  final http.Client _client;
  final Map<String, String> _cookies = {};
  String? _username;

  bool get signedIn => _cookies.containsKey('sessionid');
  String? get bookmarkAccount =>
      signedIn && _username != null ? '${_base.origin}/$_username' : null;

  Uri link(String path, [Map<String, String>? query]) {
    return _base.resolve(path).replace(queryParameters: query);
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url.origin != _base.origin) {
      throw const GuideRequestError('Alamat server Sparein tidak sesuai.');
    }
    request.followRedirects = false;
    if (_cookies.isNotEmpty) {
      request.headers['Cookie'] = _cookies.entries
          .map((entry) => '${entry.key}=${entry.value}')
          .join('; ');
    }
    final response = await _client.send(request);
    for (final header
        in response.headersSplitValues['set-cookie'] ?? <String>[]) {
      final pair = header.split(';').first;
      final separator = pair.indexOf('=');
      if (separator < 0) continue;
      final name = pair.substring(0, separator).trim();
      if (name != 'csrftoken' && name != 'sessionid') continue;
      final value = pair.substring(separator + 1).trim();
      if (value.isEmpty || header.toLowerCase().contains('max-age=0')) {
        _cookies.remove(name);
      } else {
        _cookies[name] = value;
      }
    }
    return response;
  }

  @override
  void close() => _client.close();

  Future<void> signIn(String username, String password) async {
    const localHosts = {'localhost', '127.0.0.1', '10.0.2.2', '::1'};
    final localDevelopment =
        _base.scheme == 'http' && localHosts.contains(_base.host);
    if (_base.scheme != 'https' && !localDevelopment) {
      throw const GuideRequestError(
        'Gunakan alamat HTTPS Sparein untuk masuk.',
      );
    }
    _cookies.clear();
    final login = link('/accounts/login/', {'next': '/guides/'});
    _check(await get(login).timeout(const Duration(seconds: 12)));
    final response = await _post(login, {
      'username': username,
      'password': password,
      'next': '/guides/',
    });
    if (response.statusCode != 302 || !signedIn) {
      _cookies.clear();
      throw const GuideRequestError(
        'Gagal masuk. Periksa nama pengguna dan kata sandi.',
      );
    }
    _username = username;
  }

  Future<void> signOut() async {
    try {
      await _post(link('/accounts/logout/'), {});
    } finally {
      _cookies.clear();
      _username = null;
    }
  }

  Future<List<GuideDevice>> loadEditorDevices() async {
    final response = await get(link('/guides/create/'))
        .timeout(const Duration(seconds: 12));
    _check(response);
    final options = html
        .parse(response.body)
        .querySelectorAll('select[name="device"] option');
    final devices = <GuideDevice>[];
    for (final option in options) {
      final id = int.tryParse(option.attributes['value'] ?? '');
      if (id != null) devices.add((id: id, name: option.text.trim()));
    }
    if (devices.isEmpty) {
      throw const GuideRequestError(
        'Perangkat belum tersedia di formulir Django.',
      );
    }
    return devices;
  }

  Future<int> createGuide(Map<String, String> fields) async {
    final response = await _post(link('/guides/create/'), fields, json: true);
    if (response.statusCode == 400) {
      throw const GuideRequestError(
        'Django menolak isian. Periksa data dan coba lagi.',
      );
    }
    _check(response);
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data['id'] as int;
  }

  Future<GuideWebInfo?> loadWebInfo(String? path) async {
    if (path == null || !path.startsWith('/guides/') || path.startsWith('//')) {
      return null;
    }
    final response = await get(link(path)).timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) return null;
    final page = html.parse(response.body);
    if (page.querySelector('.guide-detail__side') == null) return null;
    return (
      tools: page
          .querySelectorAll('.guide-tools li')
          .map((item) => item.text.trim())
          .toList(),
      partsPath: page
          .querySelector('.guide-detail__side a[href^="/parts/"]')
          ?.attributes['href'],
    );
  }

  Future<http.Response> _post(
    Uri uri,
    Map<String, String> fields, {
    bool json = false,
  }) {
    final csrf = _cookies['csrftoken'];
    if (csrf == null) {
      throw const GuideRequestError(
        'Sesi berakhir. Masuk kembali untuk melanjutkan.',
      );
    }
    return post(
      uri,
      headers: {
        'Referer': uri.toString(),
        'X-CSRFToken': csrf,
        if (json) 'Accept': 'application/json',
      },
      body: {...fields, 'csrfmiddlewaretoken': csrf},
    ).timeout(const Duration(seconds: 12));
  }

  void _check(http.Response response) {
    if (response.statusCode == 403) {
      throw const GuideRequestError(
        'Formulir ini tersedia untuk kontributor dan admin.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const GuideRequestError(
        'Sparein tidak dapat memuat permintaan ini.',
      );
    }
  }
}
