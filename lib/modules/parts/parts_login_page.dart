import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';
import 'package:sparein_mobile/modules/parts/parts_service.dart';
import 'package:sparein_mobile/modules/parts/widgets/parts_widgets.dart';

/// Masuk dengan akun Sparein untuk mendapat token DRF.
///
/// Dipakai modul Suku Cadang dan menu akun global. Kembali `true` lewat
/// `Navigator.pop` kalau berhasil.
class PartsLoginPage extends StatefulWidget {
  const PartsLoginPage({super.key, required this.service});

  final PartsService service;

  @override
  State<PartsLoginPage> createState() => _PartsLoginPageState();
}

class _PartsLoginPageState extends State<PartsLoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;
  bool _loading = false;

  /// Pesan gagal masuk terakhir, tampil di [DangerNote] di atas kolom.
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
      await widget.service.login(username, _password.text);
    } on ApiException catch (e) {
      error = e.statusCode == 400
          ? 'Username atau password salah.'
          : 'Gagal masuk (kode ${e.statusCode}). Coba lagi nanti.';
    } on PartsLoginException catch (e) {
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
              'Masuk dengan akun Sparein. Member bisa melihat harga, '
              'Contributor bisa menambah suku cadang.',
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
          ],
        ),
      ),
    );
  }
}
