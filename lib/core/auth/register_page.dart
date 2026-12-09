import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/auth_service.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';
import 'package:sparein_mobile/core/widgets/form_widgets.dart';

/// Daftar akun Member baru, aturannya sama dengan halaman daftar di web.
///
/// Kembali `true` lewat `Navigator.pop` kalau berhasil, dan langsung masuk.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.service});

  final AuthService? service;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  late final AuthService _service = widget.service ?? AuthService();
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _hidePassword = true;
  bool _loading = false;
  String? _error;
  Map<String, String> _fieldErrors = const {};

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _fieldErrors = const {};
    });
    final username = _username.text.trim();
    String? error;
    var fieldErrors = const <String, String>{};
    try {
      await _service.register(
        username: username,
        password: _password.text,
        confirmation: _confirmation.text,
      );
    } on AuthException catch (e) {
      fieldErrors = e.fieldErrors;
      // error per kolom tampil di kolomnya, sisanya di kotak merah atas
      error = fieldErrors.isEmpty ? e.message : fieldErrors['form'];
    } catch (_) {
      error = 'Gagal mendaftar. Periksa koneksi lalu coba lagi.';
    }
    if (!mounted) return;
    final failed = error != null || fieldErrors.isNotEmpty;
    setState(() {
      _loading = false;
      _error = error;
      _fieldErrors = fieldErrors;
    });
    if (failed) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Akun $username sudah dibuat. Selamat datang!')),
      );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: Form(
        key: _formKey,
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Daftar akun Sparein', style: text.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Akun baru langsung jadi Member. Kamu bisa lihat harga, '
                'simpan panduan, dan mencatat perbaikan.',
                style: text.bodyMedium?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 24),
              if (_error != null) ...[
                DangerNote(_error!),
                const SizedBox(height: 16),
              ],
              const FieldLabel('Username', required: true),
              TextFormField(
                key: const ValueKey('register-username'),
                controller: _username,
                autofillHints: const [AutofillHints.newUsername],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  errorText: _fieldErrors['username'],
                  errorMaxLines: 3,
                ),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Username wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 16),
              const FieldLabel('Password', required: true),
              TextFormField(
                key: const ValueKey('register-password'),
                controller: _password,
                obscureText: _hidePassword,
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  helperText: 'Minimal 8 karakter, jangan cuma angka.',
                  helperMaxLines: 2,
                  errorText: _fieldErrors['password'],
                  errorMaxLines: 4,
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
              const SizedBox(height: 16),
              const FieldLabel('Ulangi password', required: true),
              TextFormField(
                key: const ValueKey('register-confirmation'),
                controller: _confirmation,
                obscureText: _hidePassword,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  errorText: _fieldErrors['confirmation'],
                  errorMaxLines: 3,
                ),
                validator: (value) =>
                    value != _password.text ? 'Password tidak sama.' : null,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Daftar'),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Sudah punya akun?', style: text.bodyMedium),
                  TextButton(
                    onPressed: _loading ? null : () => Navigator.pop(context),
                    child: const Text('Masuk'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
