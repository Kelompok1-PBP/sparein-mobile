import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/modules/devices/device_detail_page.dart';
import 'package:sparein_mobile/modules/devices/devices_service.dart';
import 'package:sparein_mobile/modules/devices/models/device.dart';
import 'package:sparein_mobile/modules/diagnostics/widgets/load_error.dart';

/// M1 Devices: katalog perangkat dari `/api/v1/devices/`.
class DevicesPage extends StatefulWidget {
  const DevicesPage({super.key, this.service});

  /// Bisa diganti di test, default-nya memanggil web service Django.
  final DevicesService? service;

  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  late final DevicesService _service = widget.service ?? DevicesService();
  final _search = TextEditingController();
  String _query = '';
  String? _category;

  /// Slug ke nama kategori, diambil dari hasil tanpa filter kategori supaya
  /// chip tidak hilang saat satu kategori dipilih.
  final Map<String, String> _categories = {};
  late Future<List<Device>> _future;

  bool get _filtered => _query.isNotEmpty || _category != null;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<List<Device>> _load() async {
    final devices = await _service.fetchDevices(q: _query, category: _category);
    if (_category == null && mounted) {
      setState(() {
        for (final d in devices) {
          if (d.category.isNotEmpty) _categories[d.category] = d.categoryName;
        }
      });
    }
    return devices;
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  Future<void> _refresh() async {
    _reload();
    try {
      await _future;
    } catch (_) {
      // Error-nya ditampilkan FutureBuilder.
    }
  }

  void _submitSearch(String value) {
    _query = value.trim();
    _reload();
  }

  void _toggleCategory(String slug) {
    _category = _category == slug ? null : slug;
    _reload();
  }

  void _resetFilters() {
    _search.clear();
    _query = '';
    _category = null;
    _reload();
  }

  void _openDetail(Device device) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DeviceDetailPage(
          slug: device.slug,
          title: device.name,
          service: _service,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perangkat')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: _submitSearch,
              decoration: const InputDecoration(
                hintText: 'Cari nama perangkat',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          if (_categories.isNotEmpty)
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final e in _categories.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(e.value),
                        selected: _category == e.key,
                        onSelected: (_) => _toggleCategory(e.key),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: FutureBuilder<List<Device>>(
                future: _future,
                builder: _buildResults,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(BuildContext context, AsyncSnapshot<List<Device>> s) {
    if (s.connectionState != ConnectionState.done) {
      return const Center(child: CircularProgressIndicator());
    }
    if (s.hasError) {
      return LoadError(message: 'Gagal memuat perangkat.', onRetry: _reload);
    }
    final devices = s.data!;
    if (devices.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(32),
        children: [
          const Text('Perangkat tidak ditemukan.', textAlign: TextAlign.center),
          if (_filtered)
            TextButton(
              onPressed: _resetFilters,
              child: const Text('Reset filter'),
            ),
        ],
      );
    }
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.75,
      ),
      itemCount: devices.length,
      itemBuilder: (_, i) =>
          DeviceCard(device: devices[i], onTap: () => _openDetail(devices[i])),
    );
  }
}

/// Meniru `devices/_card.html`: gambar 4:3 di atas, nama, lalu merek.
class DeviceCard extends StatelessWidget {
  const DeviceCard({super.key, required this.device, this.onTap});

  final Device device;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 4 / 3,
              child: ColoredBox(
                color: theme.colorScheme.surfaceContainerLow,
                child: DeviceImage(url: device.imageUrl),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  if (device.brand.isNotEmpty)
                    Text(device.brand, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gambar device, ikon pengganti kalau kosong atau gagal dimuat.
class DeviceImage extends StatelessWidget {
  const DeviceImage({super.key, required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    const placeholder = Center(
      child: Icon(Icons.inventory_2_outlined, size: 40),
    );
    if (url.isEmpty) return placeholder;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Image.network(
        url,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}
