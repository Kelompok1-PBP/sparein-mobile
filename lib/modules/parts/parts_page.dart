import 'package:material_ui/material_ui.dart';

class PartsPage extends StatelessWidget {
  const PartsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Parts')),
      body: const Center(child: Text('Parts')),
    );
  }
}
