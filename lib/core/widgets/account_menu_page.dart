import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/auth_service.dart';
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/auth/register_page.dart';
import 'package:sparein_mobile/core/auth/sign_in_page.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';

/// Menu akun dari avatar, ngikut frame mobile-menu-member di Figma.
/// Masuk dan daftar di sini sama dengan yang dipakai semua modul.
class AccountMenuPage extends StatelessWidget {
  const AccountMenuPage({required this.auth, this.service, super.key});

  final AuthState auth;

  /// Diisi pas test, default-nya [AuthService] dengan [auth] ini.
  final AuthService? service;

  AuthService get _service => service ?? AuthService(auth: auth);

  Future<void> _signIn(BuildContext context) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => SignInPage(service: _service)),
    );
  }

  Future<void> _register(BuildContext context) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => RegisterPage(service: _service)),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await _service.logout();
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Kamu sudah keluar.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Image.asset(
          'assets/brand/sparein_logo.png',
          width: 111,
          height: 28,
          semanticLabel: 'Sparein',
        ),
        actions: [
          IconButton(
            tooltip: 'Tutup menu',
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: auth,
        builder: (context, _) => ListView(
          children: auth.isLoggedIn
              ? [
                  _Identity(username: auth.username ?? '', role: auth.role),
                  const Divider(height: 1),
                  _MenuItem(
                    icon: Icons.logout,
                    label: 'Keluar',
                    color: AppColors.danger,
                    onTap: () => _signOut(context),
                  ),
                ]
              : [
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Masuk atau daftar buat lihat harga, simpan panduan, '
                      'dan mencatat perbaikanmu.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                  const Divider(height: 1),
                  _MenuItem(
                    icon: Icons.login,
                    label: 'Masuk',
                    color: AppColors.blue700,
                    onTap: () => _signIn(context),
                  ),
                  _MenuItem(
                    icon: Icons.person_add_alt,
                    label: 'Daftar akun baru',
                    color: AppColors.blue700,
                    onTap: () => _register(context),
                  ),
                ],
        ),
      ),
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity({required this.username, this.role});

  final String username;
  final String? role;

  static const _roleLabels = {
    'member': 'Member',
    'contributor': 'Contributor',
    'admin': 'Admin',
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.blue100,
            foregroundColor: AppColors.blue700,
            child: Text(
              username.isEmpty ? '?' : username.characters.first.toUpperCase(),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  username,
                  style: Theme.of(context).textTheme.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
                if (_roleLabels[role] != null)
                  Text(
                    _roleLabels[role]!,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.muted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label, style: TextStyle(color: color)),
      onTap: onTap,
    );
  }
}
