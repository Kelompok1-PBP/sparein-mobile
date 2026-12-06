import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/modules/diagnostics/models/device_option.dart';
import 'package:sparein_mobile/modules/diagnostics/models/ranked_cause.dart';
import 'package:sparein_mobile/modules/diagnostics/models/symptom.dart';
import 'package:sparein_mobile/modules/diagnostics/screens/symptom_detail_screen.dart';
import 'package:sparein_mobile/modules/diagnostics/services/diagnostics_service.dart';
import 'package:sparein_mobile/modules/diagnostics/widgets/load_error.dart';
import 'package:sparein_mobile/modules/diagnostics/widgets/severity_chip.dart';

/// Centang gejala, terus muncul kemungkinan penyebabnya.
class DiagnoseScreen extends StatefulWidget {
  const DiagnoseScreen({
    required this.device,
    required this.service,
    super.key,
  });

  final DeviceOption device;
  final DiagnosticsService service;

  @override
  State<DiagnoseScreen> createState() => _DiagnoseScreenState();
}

class _DiagnoseScreenState extends State<DiagnoseScreen> {
  late Future<List<Symptom>> _symptomsFuture;
  final Set<int> _ticked = {};

  /// null kalau belum ada yang dicentang
  Future<List<RankedCause>>? _rankingFuture;

  @override
  void initState() {
    super.initState();
    // di initState biar ga request ulang tiap rebuild
    _symptomsFuture = widget.service.fetchSymptoms(widget.device.slug);
  }

  Future<void> _reload() async {
    final future = widget.service.fetchSymptoms(widget.device.slug);
    setState(() {
      _symptomsFuture = future;
    });
    try {
      await future;
    } on Object {
      // error udah ditampilin FutureBuilder
    }
  }

  void _toggle(Symptom symptom, bool checked) {
    setState(() {
      if (checked) {
        _ticked.add(symptom.id);
      } else {
        _ticked.remove(symptom.id);
      }
      // hitung ulang tiap centang berubah, sama kayak web
      _rankingFuture = _ticked.isEmpty
          ? null
          : widget.service.diagnose(widget.device.slug, _ticked);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.device.name)),
      body: FutureBuilder<List<Symptom>>(
        future: _symptomsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return LoadError(
              message: 'Gagal memuat gejala. ${describeError(snapshot.error!)}',
              onRetry: _reload,
            );
          }

          final symptoms = snapshot.data ?? const <Symptom>[];
          if (symptoms.isEmpty) {
            return const Center(
              child: Text('Belum ada gejala untuk perangkat ini.'),
            );
          }

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(8),
              children: [
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('Centang gejala yang kamu alami.'),
                ),
                for (final symptom in symptoms)
                  CheckboxListTile(
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _ticked.contains(symptom.id),
                    onChanged: (checked) => _toggle(symptom, checked ?? false),
                    title: Text(symptom.title),
                    subtitle: Align(
                      alignment: Alignment.centerLeft,
                      child: SeverityChip(
                        severity: symptom.severity,
                        label: symptom.severityLabel,
                      ),
                    ),
                    secondary: IconButton(
                      tooltip: 'Detail gejala',
                      icon: const Icon(Icons.info_outline),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SymptomDetailScreen(symptom: symptom),
                        ),
                      ),
                    ),
                  ),
                const Divider(height: 32),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'Kemungkinan penyebab',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 8),
                _buildRanking(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRanking() {
    final rankingFuture = _rankingFuture;
    if (rankingFuture == null) {
      return const Padding(
        padding: EdgeInsets.all(8),
        child: Text(
          'Centang minimal satu gejala untuk melihat kemungkinan penyebab.',
        ),
      );
    }

    return FutureBuilder<List<RankedCause>>(
      future: rankingFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LinearProgressIndicator();
        }

        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              'Gagal menghitung penyebab. ${describeError(snapshot.error!)}',
            ),
          );
        }

        final causes = snapshot.data ?? const <RankedCause>[];
        if (causes.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(8),
            child: Text('Belum ada penyebab yang cocok dengan gejala ini.'),
          );
        }

        return Column(
          children: [
            for (final cause in causes)
              Card(
                child: ListTile(
                  title: Text(cause.title),
                  subtitle: cause.note.isEmpty ? null : Text(cause.note),
                  trailing: Chip(label: Text(cause.likelihoodLabel)),
                ),
              ),
          ],
        );
      },
    );
  }
}
