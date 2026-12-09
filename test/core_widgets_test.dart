import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/theme/app_theme.dart';
import 'package:sparein_mobile/core/widgets/page_header.dart';
import 'package:sparein_mobile/core/widgets/sparein_app_bar.dart';

Widget _app(AuthState auth) => MaterialApp(
  theme: buildAppTheme(),
  home: Scaffold(
    appBar: SpareinAppBar(auth: auth),
    body: const PageHeader(title: 'Diagnosa masalah', subtitle: 'Ringkasan'),
  ),
);

void main() {
  testWidgets('header nampilin logo dan judul halaman', (tester) async {
    await tester.pumpWidget(_app(AuthState()));
    expect(find.bySemanticsLabel('Sparein'), findsOneWidget);
    expect(find.text('Diagnosa masalah'), findsOneWidget);
    expect(find.text('Ringkasan'), findsOneWidget);
  });

  testWidgets('tamu lihat tombol Masuk di menu akun', (tester) async {
    await tester.pumpWidget(_app(AuthState()));
    await tester.tap(find.bySemanticsLabel('Menu akun'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Keluar'), findsNothing);
  });

  testWidgets('avatar pakai huruf depan, Keluar menghapus sesi', (
    tester,
  ) async {
    final auth = AuthState()..signIn(token: 't', username: 'sari_ayu');
    await tester.pumpWidget(_app(auth));
    expect(find.text('S'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Menu akun'));
    await tester.pumpAndSettle();
    expect(find.text('sari_ayu'), findsOneWidget);

    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(auth.isLoggedIn, isFalse);
    expect(find.text('Kamu sudah keluar.'), findsOneWidget);
  });
}
