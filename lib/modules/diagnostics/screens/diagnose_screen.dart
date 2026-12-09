import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/sign_in_page.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';
import 'package:sparein_mobile/core/widgets/info_note.dart';
import 'package:sparein_mobile/modules/diagnostics/models/device_option.dart';
import 'package:sparein_mobile/modules/diagnostics/models/ranked_cause.dart';
import 'package:sparein_mobile/modules/diagnostics/models/symptom.dart';
import 'package:sparein_mobile/modules/diagnostics/screens/symptom_detail_screen.dart';
import 'package:sparein_mobile/modules/diagnostics/services/diagnostics_service.dart';
import 'package:sparein_mobile/modules/diagnostics/widgets/load_error.dart';
import 'package:sparein_mobile/modules/diagnostics/widgets/diagnose_cards.dart';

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
  bool _saving = false;

  /// Simpan hasil ke riwayat, minta masuk dulu kalau belum.
  Future<void> _save() async {
    if (_saving || _ticked.isEmpty) return;
    final signedIn = await widget.service.ensureSignedIn(
      (service) => Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => SignInPage(service: service)),
      ),
    );
    if (!signedIn || !mounted) return;
    setState(() => _saving = true);
    String message;
    try {
      await widget.service.saveSession(widget.device.slug, _ticked);
      message = 'Hasil diagnosa tersimpan di riwayat.';
    } on Object catch (error) {
      message = 'Gagal menyimpan. ${describeError(error)}';
    }
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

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
      appBar: AppBar(title: const Text('Diagnosa masalah')),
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
          final text = Theme.of(context).textTheme;
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                _buildDeviceCard(),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Ganti perangkat'),
                  ),
                ),
                const SizedBox(height: 8),
                Text('Kemungkinan masalah', style: text.titleLarge),
                const SizedBox(height: 8),
                _buildRanking(),
                const SizedBox(height: 16),
                const InfoNote(
                  'Hasil ini perkiraan. Kalau ragu atau barangnya berisiko, '
                  'bawa ke teknisi.',
                ),
                const SizedBox(height: 24),
                Text('Gejala yang kamu alami', style: text.titleLarge),
                const SizedBox(height: 4),
                Text(
                  symptoms.isEmpty
                      ? 'Belum ada gejala untuk perangkat ini.'
                      : 'Centang yang kamu alami, boleh lebih dari satu.',
                  style: text.bodyMedium?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 12),
                for (final symptom in symptoms)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SymptomCheckCard(
                      symptom: symptom,
                      checked: _ticked.contains(symptom.id),
                      onChanged: (checked) => _toggle(symptom, checked),
                      onDetail: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SymptomDetailScreen(symptom: symptom),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDeviceCard() {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            DeviceThumb(imageUrl: widget.device.imageUrl),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.device.name, style: text.titleMedium),
                  if (widget.device.brand.isNotEmpty)
                    Text(
                      widget.device.brand,
                      style: text.bodyMedium?.copyWith(color: AppColors.muted),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRanking() {
    final muted = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: AppColors.muted);
    final rankingFuture = _rankingFuture;
    if (rankingFuture == null) {
      return Text(
        'Centang minimal satu gejala untuk melihat kemungkinan penyebab.',
        style: muted,
      );
    }

    return FutureBuilder<List<RankedCause>>(
      future: rankingFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LinearProgressIndicator();
        }

        if (snapshot.hasError) {
          return Text(
            'Gagal menghitung penyebab. ${describeError(snapshot.error!)}',
            style: muted,
          );
        }

        final causes = snapshot.data ?? const <RankedCause>[];
        if (causes.isEmpty) {
          return Text(
            'Belum ada penyebab yang cocok dengan gejala ini.',
            style: muted,
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ada ${causes.length} kemungkinan penyebab', style: muted),
            const SizedBox(height: 8),
            for (final (i, cause) in causes.indexed)
              CauseCard(rank: i + 1, cause: cause),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.bookmark_add_outlined),
              label: const Text('Simpan hasil'),
            ),
          ],
        );
      },
    );
  }
}
