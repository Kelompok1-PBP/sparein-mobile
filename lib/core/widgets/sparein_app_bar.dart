import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';
import 'package:sparein_mobile/core/widgets/account_menu_page.dart';

/// Header halaman utama tiap modul: logo di kiri, avatar buat buka menu akun.
class SpareinAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SpareinAppBar({this.auth, super.key});

  /// Diisi pas test, default-nya AuthState.instance.
  final AuthState? auth;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    final state = auth ?? AuthState.instance;
    return AppBar(
      automaticallyImplyLeading: false,
      title: Image.asset(
        'assets/brand/sparein_logo.png',
        width: 111,
        height: 28,
        semanticLabel: 'Sparein',
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: ListenableBuilder(
            listenable: state,
            builder: (context, _) => _Avatar(
              username: state.username,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  fullscreenDialog: true,
                  builder: (_) => AccountMenuPage(auth: state),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.username, required this.onTap});

  final String? username;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = username;
    return Semantics(
      button: true,
      label: 'Menu akun',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: CircleAvatar(
          radius: 16,
          backgroundColor: AppColors.blue100,
          foregroundColor: AppColors.blue700,
          child: name == null || name.isEmpty
              ? const Icon(Icons.person_outline, size: 18)
              : Text(
                  name.characters.first.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }
}
