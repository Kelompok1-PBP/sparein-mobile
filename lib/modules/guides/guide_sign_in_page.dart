import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/modules/guides/guide_session.dart';
import 'package:sparein_mobile/modules/guides/guide_widgets.dart';

class GuideSignInPage extends StatefulWidget {
  const GuideSignInPage({super.key, required this.session});

  final GuideSession session;

  @override
  State<GuideSignInPage> createState() => _GuideSignInPageState();
}

class _GuideSignInPageState extends State<GuideSignInPage> {
  final _form = GlobalKey<FormState>();
  String _username = '';
  String _password = '';
  String? _error;
  bool _busy = false;

  Future<void> _signIn() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.session.signIn(_username.trim(), _password);
      if (mounted) Navigator.pop(context, true);
    } on GuideRequestError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Gagal terhubung ke Sparein. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = guideTheme(context);
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Masuk ke Sparein')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _form,
                child: AutofillGroup(
                  child: GuideSection(
                    title: 'Akun Sparein',
                    children: [
                      TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'Nama pengguna',
                        ),
                        autofillHints: const [AutofillHints.username],
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Isi nama pengguna.'
                            : null,
                        enabled: !_busy,
                        onChanged: (value) => _username = value,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'Kata sandi',
                        ),
                        autofillHints: const [AutofillHints.password],
                        obscureText: true,
                        validator: (value) => value == null || value.isEmpty
                            ? 'Isi kata sandi.'
                            : null,
                        enabled: !_busy,
                        onChanged: (value) => _password = value,
                        onFieldSubmitted: (_) => _signIn(),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy ? null : _signIn,
                        child: Text(_busy ? 'Sedang masuk…' : 'Masuk'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
