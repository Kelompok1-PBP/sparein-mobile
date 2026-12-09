import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/auth_service.dart';
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/guides/guide_bookmarks.dart';
import 'package:sparein_mobile/modules/guides/guide_session.dart';
import 'package:sparein_mobile/modules/guides/guides_page.dart';
import 'package:sparein_mobile/modules/journal/journal_service.dart';

const _base = 'https://sparein.test';

Map<String, dynamic> _guide(int id, String title, {int minutes = 20}) => {
  'id': id,
  'title': title,
  'slug': 'panduan-$id',
  'url': '/guides/panduan-$id/',
  'summary': 'Ringkasan $title',
  'device': id,
  'device_name': id == 1 ? 'iPhone 11' : 'Pixel 6',
  'difficulty': id == 1 ? 'Easy' : 'Difficult',
  'time_required_minutes': minutes,
  'warnings': <Object>[],
  'steps': [
    {'order': 1, 'title': 'Buka casing', 'image_url': ''},
  ],
};

class _Server {
  final paths = <String>[];
  bool loginOk = true;

  Future<http.Response> handle(http.Request request) async {
    final path = request.url.path;
    paths.add('${request.method} $path');
    switch (path) {
      case '/api/guides/':
        return http.Response(
          jsonEncode({
            'results': [
              _guide(1, 'Ganti baterai'),
              _guide(2, 'Ganti layar', minutes: 90),
            ],
          }),
          200,
        );
      case '/api/v1/auth/token/':
        return loginOk
            ? http.Response('{"token":"tok"}', 200)
            : http.Response('{}', 400);
      case '/api/v1/auth/me/':
        return http.Response('{"role":"contributor"}', 200);
      case '/api/v1/auth/logout/':
        return http.Response('', 204);
      case '/accounts/login/':
        return request.method == 'GET'
            ? http.Response('', 200, headers: {'set-cookie': 'csrftoken=c'})
            : http.Response('', 302, headers: {'set-cookie': 'sessionid=s'});
      case '/accounts/logout/':
        return http.Response('', 302);
      case '/guides/create/':
        return http.Response(
          '<select name="device"><option value="1">iPhone 11</option></select>',
          200,
        );
      case '/api/v1/journal/options/':
        return http.Response(
          jsonEncode({
            'devices': <Object>[],
            'guides': <Object>[],
            'prefill': {
              'guide': 'panduan-1',
              'guide_title': 'Ganti baterai',
              'device': 'iphone-11',
              'device_name': 'iPhone 11',
              'title': 'Perbaikan: Ganti baterai',
              'status': 'in_progress',
            },
          }),
          200,
        );
    }
    if (path.startsWith('/guides/panduan-')) {
      return http.Response('<p></p>', 200);
    }
    return http.Response('', 404);
  }
}

/// Simpanan di memori supaya tes tidak bergantung pada I/O file.
class _MemoryBookmarks extends GuideBookmarks {
  final _store = <String, Set<int>>{};

  @override
  Future<Set<int>> get(String account) async => {...?_store[account]};

  @override
  Future<void> set(String account, Set<int> ids) async =>
      _store[account] = {...ids};
}

class _Harness {
  _Harness(this.server, this.auth, this.directory);

  final _Server server;
  final AuthState auth;
  final Directory directory;
}

Future<_Harness> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final server = _Server();
  final client = MockClient(server.handle);
  final auth = AuthState();
  final session = GuideSession(client, baseUrl: _base);
  final directory = (await tester.runAsync(
    () => Directory.systemTemp.createTemp('panduan'),
  ))!;
  addTearDown(() => directory.deleteSync(recursive: true));
  await tester.pumpWidget(
    MaterialApp(
      home: GuidesPage(
        apiClient: ApiClient(baseUrl: _base, client: session),
        auth: auth,
        authService: AuthService(
          api: ApiClient(baseUrl: _base, auth: auth, client: client),
        ),
        journalService: JournalService(baseUrl: _base, client: client),
        session: session,
        bookmarks: _MemoryBookmarks(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return _Harness(server, auth, directory);
}

Future<void> _signIn(WidgetTester tester) async {
  await tester.enterText(find.byKey(const ValueKey('login-username')), 'kev');
  await tester.enterText(find.byKey(const ValueKey('login-password')), 'pw');
  await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<void> _menu(WidgetTester tester, String item) async {
  await tester.tap(find.byTooltip('Menu panduan'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(item));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('masuk lewat menu membuka sesi panduan, keluar menutupnya', (
    tester,
  ) async {
    final h = await _open(tester);
    await _menu(tester, 'Masuk ke Sparein');
    expect(find.text('Masuk ke Sparein'), findsOneWidget);
    await _signIn(tester);

    expect(h.auth.isLoggedIn, isTrue);
    expect(h.server.paths, contains('POST /accounts/login/'));

    await _menu(tester, 'Keluar dari akun');
    expect(h.auth.isLoggedIn, isFalse);
    expect(h.server.paths, contains('POST /api/v1/auth/logout/'));
    expect(h.server.paths, contains('POST /accounts/logout/'));
  });

  testWidgets('login dari modul lain ikut membuka sesi panduan', (
    tester,
  ) async {
    final h = await _open(tester);
    await tester.runAsync(() => h.auth.shareCredentials('kev', 'pw'));
    await tester.pumpAndSettle();
    expect(h.server.paths, contains('POST /accounts/login/'));

    h.auth.signIn(token: 't', username: 'kev');
    h.auth.signOut();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(h.server.paths, contains('POST /accounts/logout/'));
  });

  testWidgets('simpan panduan, buka daftar tersimpan, lalu hapus', (
    tester,
  ) async {
    await _open(tester);
    await tester.tap(find.text('Ganti baterai'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke Sparein'), findsOneWidget);
    await _signIn(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tersimpan'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await _menu(tester, 'Panduan tersimpan');
    expect(find.text('Panduan Tersimpan'), findsOneWidget);
    expect(find.text('Ganti baterai'), findsOneWidget);
    expect(find.text('Ganti layar'), findsNothing);
  });

  testWidgets('catat perbaikan membuka form jurnal yang sudah terisi', (
    tester,
  ) async {
    final h = await _open(tester);
    h.auth.signIn(token: 'tok', username: 'kev');
    await tester.tap(find.text('Ganti baterai'));
    await tester.pumpAndSettle();
    final journal = find.text('Catat perbaikan ini').first;
    await tester.ensureVisible(journal);
    await tester.tap(journal);
    await tester.pumpAndSettle();

    expect(find.text('Catat perbaikan'), findsOneWidget);
    expect(find.text('Perbaikan: Ganti baterai'), findsOneWidget);
  });

  testWidgets('catat perbaikan tanpa login minta masuk dulu', (tester) async {
    final h = await _open(tester);
    h.server.loginOk = false;
    await tester.tap(find.text('Ganti baterai'));
    await tester.pumpAndSettle();
    final journal = find.text('Catat perbaikan ini').first;
    await tester.ensureVisible(journal);
    await tester.tap(journal);
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke Sparein'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Catat perbaikan'), findsNothing);
  });

  testWidgets('tulis panduan minta masuk lalu membuka formulir', (
    tester,
  ) async {
    await _open(tester);
    await tester.tap(find.text('Tulis panduan'));
    await tester.pumpAndSettle();
    await _signIn(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text('1. Info dasar'), findsOneWidget);
  });

  testWidgets('filter kesulitan dan durasi', (tester) async {
    await _open(tester);
    await tester.tap(find.textContaining('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semua durasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30 menit').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan filter'));
    await tester.pumpAndSettle();
    expect(find.text('Ganti baterai'), findsOneWidget);
    expect(find.text('Ganti layar'), findsNothing);
  });

  test('simpanan panduan ditulis per akun di file JSON', () async {
    final directory = await Directory.systemTemp.createTemp('simpanan');
    addTearDown(() => directory.deleteSync(recursive: true));
    final bookmarks = GuideBookmarks(directory: () async => directory);
    expect(await bookmarks.get('a'), isEmpty);
    await bookmarks.set('a', {3, 1});
    await bookmarks.set('b', {2});
    expect(await bookmarks.get('a'), {1, 3});
    expect(await bookmarks.get('b'), {2});
  });
}
