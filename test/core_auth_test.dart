import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/auth_service.dart';
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/auth/register_page.dart';
import 'package:sparein_mobile/core/auth/sign_in_page.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/core/widgets/account_menu_page.dart';

AuthService _service(
  AuthState auth,
  Future<http.Response> Function(http.Request) handler, {
  String baseUrl = 'http://localhost',
}) {
  return AuthService(
    api: ApiClient(baseUrl: baseUrl, auth: auth, client: MockClient(handler)),
  );
}

Future<void> _pump(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<bool>(builder: (_) => page)),
            child: const Text('buka'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
}

void main() {
  group('AuthService', () {
    test(
      'login menyimpan token, meneruskan akun ke hook, lalu ambil peran',
      () async {
        final auth = AuthState();
        final shared = <String>[];
        auth.addCredentialHook((u, p) async => shared.add('$u:$p'));
        auth.addCredentialHook((u, p) async => throw Exception('hook gagal'));
        final service = _service(auth, (req) async {
          if (req.url.path == AuthService.tokenPath) {
            return http.Response('{"token":"abc"}', 200);
          }
          expect(req.headers['Authorization'], 'Token abc');
          return http.Response(
            '{"username":"kevin","role":"contributor"}',
            200,
          );
        });

        await service.login('kevin', 'rahasia');

        expect(auth.token, 'abc');
        expect(auth.role, 'contributor');
        expect(shared, ['kevin:rahasia']);
      },
    );

    test(
      'password salah, server error, dan respons rusak jadi pesan',
      () async {
        final auth = AuthState();
        var status = 400;
        var body = '{"non_field_errors":["x"]}';
        final service = _service(
          auth,
          (_) async => http.Response(body, status),
        );

        await expectLater(
          service.login('a', 'b'),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'message',
              'Username atau password salah.',
            ),
          ),
        );
        status = 503;
        await expectLater(
          service.login('a', 'b'),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'message',
              contains('kode 503'),
            ),
          ),
        );
        status = 200;
        body = '{"token":""}';
        await expectLater(
          service.login('a', 'b'),
          throwsA(isA<AuthException>()),
        );
        expect(auth.isLoggedIn, isFalse);
      },
    );

    test('server http non-lokal ditolak sebelum password dikirim', () async {
      var called = false;
      final service = _service(AuthState(), (_) async {
        called = true;
        return http.Response('{}', 200);
      }, baseUrl: 'http://sparein.example');
      await expectLater(
        service.register(username: 'a', password: 'b', confirmation: 'b'),
        throwsA(isA<AuthException>()),
      );
      expect(called, isFalse);
    });

    test('daftar langsung masuk dengan peran dari server', () async {
      final auth = AuthState();
      Map<String, dynamic>? sent;
      final service = _service(auth, (req) async {
        sent = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(
          '{"token":"baru","username":"Kevin","role":"member"}',
          201,
        );
      });
      await service.register(
        username: 'Kevin',
        password: 'kuat-sekali-1',
        confirmation: 'kuat-sekali-1',
      );
      expect(sent, {
        'username': 'Kevin',
        'password1': 'kuat-sekali-1',
        'password2': 'kuat-sekali-1',
      });
      expect(auth.username, 'Kevin');
      expect(auth.role, 'member');
    });

    test('error daftar per kolom dipetakan ke nama kolom aplikasi', () async {
      final service = _service(
        AuthState(),
        (_) async => http.Response(
          jsonEncode({
            'username': ['Pengguna dengan nama ini sudah ada.'],
            'password2': ['Dua bidang sandi tidak cocok.'],
            'lain': 'diabaikan',
          }),
          400,
        ),
      );
      try {
        await service.register(username: 'a', password: 'b', confirmation: 'c');
        fail('harus gagal');
      } on AuthException catch (e) {
        expect(e.fieldErrors, {
          'username': 'Pengguna dengan nama ini sudah ada.',
          'confirmation': 'Dua bidang sandi tidak cocok.',
        });
        expect(e.message, 'Pengguna dengan nama ini sudah ada.');
      }
    });

    test('server lama tanpa /me/ dan /logout/ tetap aman', () async {
      final auth = AuthState()..signIn(token: 't', username: 'u');
      final service = _service(auth, (_) async => http.Response('', 404));
      await service.refreshRole();
      expect(auth.role, isNull);
      await service.logout();
      expect(auth.isLoggedIn, isFalse);
      await service.logout();
    });
  });

  testWidgets('halaman masuk: validasi, gagal, lalu berhasil', (tester) async {
    final auth = AuthState();
    var attempts = 0;
    final service = _service(auth, (req) async {
      if (req.url.path == AuthService.mePath) {
        return http.Response('{"role":"member"}', 200);
      }
      attempts++;
      if (attempts == 1) return http.Response('{}', 400);
      if (attempts == 2) throw http.ClientException('putus');
      return http.Response('{"token":"ok"}', 200);
    });
    await _pump(tester, SignInPage(service: service));

    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pump();
    expect(find.text('Username wajib diisi.'), findsOneWidget);
    expect(find.text('Password wajib diisi.'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('login-username')), 'kev');
    await tester.enterText(find.byKey(const ValueKey('login-password')), 'pw');
    await tester.tap(find.byTooltip('Tampilkan password'));
    await tester.pump();
    expect(find.byTooltip('Sembunyikan password'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Username atau password salah.'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(
      find.text('Gagal masuk. Periksa koneksi lalu coba lagi.'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('buka'), findsOneWidget);
    expect(find.text('Masuk sebagai kev.'), findsOneWidget);
    expect(auth.role, 'member');
  });

  testWidgets(
    'dari halaman masuk ke daftar, daftar berhasil menutup keduanya',
    (tester) async {
      final auth = AuthState();
      final service = _service(
        auth,
        (_) async => http.Response('{"token":"t","username":"baru"}', 201),
      );
      await _pump(tester, SignInPage(service: service));

      await tester.tap(find.widgetWithText(TextButton, 'Daftar'));
      await tester.pumpAndSettle();
      expect(find.text('Daftar akun Sparein'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Masuk ke Sparein'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Daftar'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('register-username')),
        'baru',
      );
      await tester.enterText(
        find.byKey(const ValueKey('register-password')),
        'kuat-sekali-1',
      );
      await tester.enterText(
        find.byKey(const ValueKey('register-confirmation')),
        'beda',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
      await tester.pump();
      expect(find.text('Password tidak sama.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('register-confirmation')),
        'kuat-sekali-1',
      );
      await tester.tap(find.byTooltip('Tampilkan password'));
      await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
      await tester.pumpAndSettle();

      expect(find.text('buka'), findsOneWidget);
      expect(
        find.text('Akun baru sudah dibuat. Selamat datang!'),
        findsOneWidget,
      );
      expect(auth.username, 'baru');
    },
  );

  testWidgets('error daftar dari server tampil di kolom dan kotak atas', (
    tester,
  ) async {
    var calls = 0;
    final service = _service(AuthState(), (_) async {
      calls++;
      if (calls == 1) {
        return http.Response(
          jsonEncode({
            'password2': ['Kata sandi terlalu umum.'],
          }),
          400,
        );
      }
      if (calls == 2) return http.Response('{}', 500);
      throw http.ClientException('putus');
    });
    await _pump(tester, RegisterPage(service: service));
    await tester.enterText(
      find.byKey(const ValueKey('register-username')),
      'a',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-password')),
      'p',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-confirmation')),
      'p',
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Kata sandi terlalu umum.'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('kode 500'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pumpAndSettle();
    expect(
      find.text('Gagal mendaftar. Periksa koneksi lalu coba lagi.'),
      findsOneWidget,
    );
  });

  testWidgets('menu akun: daftar, peran, dan keluar menghapus token', (
    tester,
  ) async {
    final auth = AuthState();
    final paths = <String>[];
    final service = _service(auth, (req) async {
      paths.add(req.url.path);
      return http.Response('', 204);
    });
    await _pump(tester, AccountMenuPage(auth: auth, service: service));

    expect(find.text('Daftar akun baru'), findsOneWidget);
    await tester.tap(find.text('Daftar akun baru'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar akun Sparein'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke Sparein'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    auth.signIn(token: 't', username: 'kevin', role: 'contributor');
    await tester.pump();
    expect(find.text('Contributor'), findsOneWidget);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(paths, contains(AuthService.logoutPath));
    expect(auth.isLoggedIn, isFalse);
    expect(find.text('Kamu sudah keluar.'), findsOneWidget);
  });

  test('AuthState: updateRole dan hook bisa dilepas', () async {
    final auth = AuthState();
    auth.updateRole('admin');
    expect(auth.role, isNull);
    auth.signIn(token: 't', username: 'u');
    auth.updateRole('admin');
    expect(auth.role, 'admin');
    var called = false;
    Future<void> hook(String u, String p) async => called = true;
    auth.addCredentialHook(hook);
    auth.removeCredentialHook(hook);
    await auth.shareCredentials('u', 'p');
    expect(called, isFalse);
  });
}
