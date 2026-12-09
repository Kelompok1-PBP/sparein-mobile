import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/auth_service.dart';
import 'package:sparein_mobile/core/auth/register_page.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';
import 'package:sparein_mobile/core/widgets/form_widgets.dart';

/// Satu-satunya halaman masuk di aplikasi, dipakai menu akun dan semua modul.
///
/// Kembali `true` lewat `Navigator.pop` kalau berhasil masuk atau daftar.
class SignInPage extends StatefulWidget {
  const SignInPage({super.key, this.service});

  final AuthService? service;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  late final AuthService _service = widget.service ?? AuthService();
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    final username = _username.text.trim();
    String? error;
    try {
      await _service.login(username, _password.text);
    } on AuthException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Gagal masuk. Periksa koneksi lalu coba lagi.';
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
    });
    if (error != null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Masuk sebagai $username.')));
    Navigator.pop(context, true);
  }

  Future<void> _openRegister() async {
    final registered = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => RegisterPage(service: _service)),
    );
    if (registered == true && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Masuk ke Sparein', style: text.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Satu akun untuk semua fitur: lihat harga suku cadang, '
              'simpan panduan, dan catat perbaikanmu.',
              style: text.bodyMedium?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 24),
            if (_error != null) ...[
              DangerNote(_error!),
              const SizedBox(height: 16),
            ],
            const FieldLabel('Username', required: true),
            TextFormField(
              key: const ValueKey('login-username'),
              controller: _username,
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.next,
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Username wajib diisi.' : null,
            ),
            const SizedBox(height: 16),
            const FieldLabel('Password', required: true),
            TextFormField(
              key: const ValueKey('login-password'),
              controller: _password,
              obscureText: _hidePassword,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                suffixIcon: IconButton(
                  tooltip: _hidePassword
                      ? 'Tampilkan password'
                      : 'Sembunyikan password',
                  icon: Icon(
                    _hidePassword ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () =>
                      setState(() => _hidePassword = !_hidePassword),
                ),
              ),
              validator: (value) =>
                  (value ?? '').isEmpty ? 'Password wajib diisi.' : null,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Masuk'),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Belum punya akun?', style: text.bodyMedium),
                TextButton(
                  onPressed: _loading ? null : _openRegister,
                  child: const Text('Daftar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
