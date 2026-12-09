import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';
import 'package:sparein_mobile/modules/diagnostics/models/diagnosis_session.dart';
import 'package:sparein_mobile/modules/diagnostics/services/diagnostics_service.dart';
import 'package:sparein_mobile/modules/diagnostics/widgets/diagnose_cards.dart';
import 'package:sparein_mobile/modules/diagnostics/widgets/load_error.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', //
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// `9 Des 2026, 14.05`, format jam ala Indonesia.
String formatSessionTime(DateTime time) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${time.day} ${_months[time.month - 1]} ${time.year}, '
      '${two(time.hour)}.${two(time.minute)}';
}

/// Riwayat diagnosa yang pernah disimpan, sama dengan "Riwayat" di web.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({required this.service, super.key});

  final DiagnosticsService service;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<DiagnosisSession>> _future = widget.service.fetchSessions();

  Future<void> _reload() async {
    final future = widget.service.fetchSessions();
    setState(() {
      _future = future;
    });
    try {
      await future;
    } on Object {
      // error udah ditampilin FutureBuilder
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat diagnosa')),
      body: FutureBuilder<List<DiagnosisSession>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return LoadError(
              message:
                  'Gagal memuat riwayat. ${describeError(snapshot.error!)}',
              onRetry: _reload,
            );
          }
          final sessions = snapshot.data ?? const <DiagnosisSession>[];
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (sessions.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 48),
                    child: Text(
                      'Belum ada diagnosa tersimpan. Centang gejala lalu tekan '
                      '"Simpan hasil" supaya muncul di sini.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.muted),
                    ),
                  ),
                for (final session in sessions) _SessionCard(session: session),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.session});

  final DiagnosisSession session;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final time = session.createdAt;
    final symptoms = session.symptomIds.length;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(session.deviceName, style: text.titleMedium),
            const SizedBox(height: 2),
            Text(
              [
                if (time != null) formatSessionTime(time),
                '$symptoms gejala dicentang',
              ].join(' · '),
              style: text.bodySmall?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            if (session.results.isEmpty)
              Text(
                'Belum ada penyebab yang cocok saat itu.',
                style: text.bodyMedium?.copyWith(color: AppColors.muted),
              )
            else
              for (final (i, cause) in session.results.take(3).indexed)
                CauseCard(rank: i + 1, cause: cause),
          ],
        ),
      ),
    );
  }
}
