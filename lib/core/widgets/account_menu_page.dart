import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';
import 'package:sparein_mobile/modules/parts/parts_login_page.dart';
import 'package:sparein_mobile/modules/parts/parts_service.dart';

/// Menu akun dari avatar, ngikut frame mobile-menu-member di Figma.
/// Login masih pakai halaman token yang sama dengan modul Suku Cadang.
class AccountMenuPage extends StatelessWidget {
  const AccountMenuPage({required this.auth, super.key});

  final AuthState auth;

  Future<void> _signIn(BuildContext context) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PartsLoginPage(service: PartsService(auth: auth)),
      ),
    );
  }

  void _signOut(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    auth.signOut();
    Navigator.of(context).pop();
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
                  _Identity(username: auth.username ?? ''),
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
                      'Masuk buat lihat harga, kontak penjual, dan nambah data.',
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
                ],
        ),
      ),
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity({required this.username});

  final String username;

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
            child: Text(
              username,
              style: Theme.of(context).textTheme.titleMedium,
              overflow: TextOverflow.ellipsis,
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
