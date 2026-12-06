import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/diagnostics/models/device_option.dart';
import 'package:sparein_mobile/modules/diagnostics/screens/diagnose_screen.dart';
import 'package:sparein_mobile/modules/diagnostics/services/diagnostics_service.dart';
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

  void _search(String value) {
    _query = value;
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Diagnosa masalah')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: 'Cari perangkat',
                hintText: 'Contoh: iPhone 11',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              onSubmitted: _search,
            ),
          ),
          Expanded(
            child: FutureBuilder<List<DeviceOption>>(
              future: _devicesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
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
                  // dibungkus biar tetap bisa tarik-untuk-refresh pas kosong
                  return RefreshIndicator(
                    onRefresh: _reload,
                    child: const SingleChildScrollView(
                      physics: AlwaysScrollableScrollPhysics(),
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(
                          child: Text('Perangkat tidak ditemukan.'),
                        ),
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(8),
                    itemCount: devices.length,
                    itemBuilder: (context, index) {
                      final device = devices[index];
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.devices),
                          title: Text(device.name),
                          subtitle: Text(
                            [
                              device.brand,
                              device.categoryName,
                            ].where((part) => part.isNotEmpty).join(' | '),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DiagnoseScreen(
                                device: device,
                                service: _service,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
