import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Panduan tersimpan per akun, disimpan sebagai JSON di folder aplikasi.
class GuideBookmarks {
  GuideBookmarks({Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _directory;

  Future<File> _store() async {
    final directory = await _directory();
    await directory.create(recursive: true);
    return File('${directory.path}/panduan-tersimpan.json');
  }

  Future<Map<String, dynamic>> _read(File file) async {
    if (!await file.exists()) return {};
    return jsonDecode(await file.readAsString()) as Map<String, dynamic>;
  }

  Future<Set<int>> get(String account) async {
    final records = await _read(await _store());
    return (records[account] as List<dynamic>? ?? []).cast<int>().toSet();
  }

  Future<void> set(String account, Set<int> ids) async {
    final file = await _store();
    final records = await _read(file);
    records[account] = ids.toList()..sort();
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(jsonEncode(records), flush: true);
    await temporary.rename(file.path);
  }
}
