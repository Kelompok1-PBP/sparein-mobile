import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/sign_in_page.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/core/widgets/page_header.dart';
import 'package:sparein_mobile/core/widgets/sparein_app_bar.dart';
import 'package:sparein_mobile/modules/diagnostics/models/device_option.dart';
import 'package:sparein_mobile/modules/diagnostics/screens/diagnose_screen.dart';
import 'package:sparein_mobile/modules/diagnostics/screens/history_screen.dart';
import 'package:sparein_mobile/modules/diagnostics/services/diagnostics_service.dart';
import 'package:sparein_mobile/modules/diagnostics/widgets/diagnose_cards.dart';
import 'package:sparein_mobile/modules/diagnostics/widgets/load_error.dart';

/// Tab Diagnostics, pilih perangkat yang mau didiagnosa.
class DiagnosticsPage extends StatefulWidget {
  const DiagnosticsPage({super.key, this.api});

  /// Diisi pas test, pakai ApiClient + MockClient.
  final ApiClient? api;

  @override
  State<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends State<DiagnosticsPage> {
  late final DiagnosticsService _service = DiagnosticsService(api: widget.api);
  late Future<List<DeviceOption>> _devicesFuture;
  String _query = '';

  @override
  void initState() {
    super.initState();
    // di initState biar ga request ulang tiap rebuild
    _devicesFuture = _service.fetchDevices();
  }

  Future<void> _reload() async {
    final future = _service.fetchDevices(query: _query);
    setState(() {
      _devicesFuture = future;
    });
    try {
      await future;
    } on Object {
      // error udah ditampilin FutureBuilder
    }
  }

  Future<void> _openHistory() async {
    final signedIn = await _service.ensureSignedIn(
      (service) => Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => SignInPage(service: service)),
      ),
    );
    if (!signedIn || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => HistoryScreen(service: _service)),
    );
  }

  void _search(String value) {
    _query = value;
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: const SpareinAppBar(),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            PageHeader(
              title: 'Diagnosa masalah',
              subtitle: 'Pilih perangkatmu dulu, lalu centang gejala yang kamu alami.',
              trailing: IconButton(
                tooltip: 'Riwayat diagnosa',
                icon: const Icon(Icons.history),
                onPressed: _openHistory,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Perangkat apa yang bermasalah?',
                        style: text.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        textInputAction: TextInputAction.search,
                        decoration: const InputDecoration(
                          hintText: 'Ketik nama perangkat',
                          prefixIcon: Icon(Icons.search),
                        ),
                        onSubmitted: _search,
                      ),
                      const SizedBox(height: 12),
                      _buildDevices(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDevices() {
    return FutureBuilder<List<DeviceOption>>(
      future: _devicesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return LoadError(
            message:
                'Gagal memuat perangkat. ${describeError(snapshot.error!)}',
            onRetry: _reload,
          );
        }

        final devices = snapshot.data ?? const <DeviceOption>[];
        if (devices.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('Perangkat tidak ditemukan.')),
          );
        }

        return Column(
          children: [
            for (final device in devices)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DeviceRow(
                  device: device,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          DiagnoseScreen(device: device, service: _service),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
