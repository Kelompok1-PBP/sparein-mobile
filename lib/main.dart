import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/theme/app_theme.dart';
import 'package:sparein_mobile/core/widgets/app_shell.dart';

void main() {
  runApp(const SpareinApp());
}

class SpareinApp extends StatelessWidget {
  const SpareinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sparein',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const AppShell(),
    );
  }
}
