import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/parts/parts_service.dart';

/// Masuk dengan akun Sparein untuk mendapat token DRF.
///
/// Kembali `true` lewat `Navigator.pop` kalau berhasil.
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

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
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
    setState(() => _loading = false);
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text('Masuk sebagai $username.')));
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Masuk ke Sparein')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Masuk dengan akun Sparein. Member bisa melihat harga, '
              'Contributor bisa menambah suku cadang.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _username,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Username',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Username wajib diisi.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              obscureText: _hidePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Password',
                border: const OutlineInputBorder(),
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
