import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';
import 'package:sparein_mobile/modules/devices/devices_page.dart';
import 'package:sparein_mobile/modules/devices/devices_service.dart';
import 'package:sparein_mobile/modules/devices/models/device.dart';
import 'package:sparein_mobile/modules/diagnostics/widgets/load_error.dart';

/// Detail satu device dari `/api/v1/devices/<slug>/`.
class DeviceDetailPage extends StatefulWidget {
  const DeviceDetailPage({
    super.key,
    required this.slug,
    required this.title,
    required this.service,
  });

  final String slug;

  /// Nama dari kartu katalog, tampil di AppBar selagi detail dimuat.
  final String title;
  final DevicesService service;

  @override
  State<DeviceDetailPage> createState() => _DeviceDetailPageState();
}

class _DeviceDetailPageState extends State<DeviceDetailPage> {
  late Future<Device> _future = widget.service.fetchDevice(widget.slug);

  void _reload() {
    setState(() {
      _future = widget.service.fetchDevice(widget.slug);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: FutureBuilder<Device>(
        future: _future,
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (s.hasError) {
            return LoadError(
              message: 'Gagal memuat detail perangkat.',
              onRetry: _reload,
            );
          }
          return _DeviceDetail(device: s.data!);
        },
      ),
    );
  }
}

class _DeviceDetail extends StatelessWidget {
  const _DeviceDetail({required this.device});

  final Device device;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: AppColors.muted);
    final score = device.repairabilityScore;
    final facts = <(String, String)>[
      if (device.brand.isNotEmpty) ('Merek', device.brand),
      if (device.categoryName.isNotEmpty) ('Kategori', device.categoryName),
      if (device.releaseYear != null) ('Tahun rilis', '${device.releaseYear}'),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SizedBox(
          height: 220,
          child: ColoredBox(
            color: theme.colorScheme.surfaceContainerLow,
            child: DeviceImage(url: device.imageUrl),
          ),
        ),
        const SizedBox(height: 16),
        Text(device.name, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        for (final (label, value) in facts)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text('$label: $value', style: theme.textTheme.bodyMedium),
          ),
        const SizedBox(height: 12),
        Text('Skor kemudahan perbaikan', style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        if (score == null)
          const Text('Belum dinilai')
        else ...[
          Text('$score / 10'),
          const SizedBox(height: 4),
          LinearProgressIndicator(value: score / 10),
        ],
        if (device.summary.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Ringkasan', style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(device.summary),
        ],
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 220,
                child: ColoredBox(
                  color: AppColors.blue50,
                  child: DeviceImage(url: device.imageUrl),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(device.name, style: text.headlineSmall),
        const SizedBox(height: 8),
        for (final (label, value) in facts)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text('$label: $value', style: muted),
          ),
        if (device.summary.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(device.summary, style: text.bodyLarge),
        ],
        const SizedBox(height: 24),
        Text('Skor perbaikan', style: text.titleMedium),
        const SizedBox(height: 8),
        if (score == null)
          Text('Belum dinilai', style: muted)
        else
          Row(
            children: [
              Expanded(child: _ScoreBar(score: score)),
              const SizedBox(width: 12),
              Text('$score / 10', style: text.titleMedium),
            ],
          ),
      ],
    );
  }
}

/// Skor perbaikan 10 kotak, yang terisi oranye kayak di Figma.
class _ScoreBar extends StatelessWidget {
  const _ScoreBar({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 10; i++)
          Expanded(
            child: Container(
              height: 8,
              margin: EdgeInsets.only(right: i == 9 ? 0 : 4),
              decoration: BoxDecoration(
                color: i < score ? AppColors.warning : AppColors.blue100,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
      ],
    );
  }
}
