import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';
import 'package:sparein_mobile/modules/diagnostics/models/symptom.dart';
import 'package:sparein_mobile/modules/diagnostics/widgets/severity_chip.dart';

/// Detail satu gejala (P21).
class SymptomDetailScreen extends StatelessWidget {
  const SymptomDetailScreen({required this.symptom, super.key});

  final Symptom symptom;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail gejala')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(symptom.title, style: text.headlineSmall)),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: SeverityChip(
                  severity: symptom.severity,
                  label: symptom.severityLabel,
                ),
              ),
            ],
          ),
          if (symptom.deviceName.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              symptom.deviceName,
              style: text.bodyMedium?.copyWith(color: AppColors.muted),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                symptom.description.isEmpty
                    ? 'Belum ada deskripsi.'
                    : symptom.description,
                style: text.bodyLarge,
              ),
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Kembali ke diagnosa'),
          ),
        ],
      ),
    );
  }
}
