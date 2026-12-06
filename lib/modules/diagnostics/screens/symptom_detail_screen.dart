import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/modules/diagnostics/models/symptom.dart';
import 'package:sparein_mobile/modules/diagnostics/widgets/detail_row.dart';
import 'package:sparein_mobile/modules/diagnostics/widgets/severity_chip.dart';

/// Detail satu gejala.
class SymptomDetailScreen extends StatelessWidget {
  const SymptomDetailScreen({required this.symptom, super.key});

  final Symptom symptom;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(symptom.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(symptom.title, style: textTheme.headlineSmall),
            const SizedBox(height: 8),
            SeverityChip(
              severity: symptom.severity,
              label: symptom.severityLabel,
            ),
            const SizedBox(height: 16),
            Text(
              symptom.description.isEmpty
                  ? 'Belum ada deskripsi.'
                  : symptom.description,
            ),
            const SizedBox(height: 16),
            DetailRow('Perangkat', symptom.deviceName),
            DetailRow('Keparahan', symptom.severityLabel),
            DetailRow('Kode', symptom.slug),
          ],
        ),
      ),
    );
  }
}
