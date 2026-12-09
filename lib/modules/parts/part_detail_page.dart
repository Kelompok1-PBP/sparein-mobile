import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';
import 'package:sparein_mobile/core/widgets/info_note.dart';
import 'package:sparein_mobile/modules/parts/models/part.dart';
import 'package:sparein_mobile/modules/parts/parts_service.dart';
import 'package:sparein_mobile/modules/parts/widgets/parts_widgets.dart';
import 'package:url_launcher/url_launcher.dart';

/// Data toko yang lebih lama dari ini ditandai mungkin sudah berubah.
const _staleDays = 30;

/// Detail satu suku cadang dari `/api/v1/parts/<slug>/`.
class PartDetailPage extends StatefulWidget {
  const PartDetailPage({
    super.key,
    required this.slug,
    required this.title,
    this.service,
  });

  final String slug;

  /// Nama dari halaman daftar, dipakai di AppBar selama detail dimuat.
  final String title;
  final PartsService? service;

  @override
  State<PartDetailPage> createState() => _PartDetailPageState();
}

class _PartDetailPageState extends State<PartDetailPage> {
  late final PartsService _service = widget.service ?? PartsService();
  late Future<Part> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchPart(widget.slug);
  }

  void _reload() {
    setState(() {
      _future = _service.fetchPart(widget.slug);
    });
  }

  Future<void> _refresh() async {
    final future = _service.fetchPart(widget.slug);
    setState(() {
      _future = future;
    });
    try {
      await future;
    } catch (_) {
      // Error-nya ditampilkan FutureBuilder.
    }
  }

  Future<void> _copy(String text, String message) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Buka toko di aplikasi luar. Kalau gagal, tautannya disalin supaya tetap
  /// bisa dibuka manual.
  Future<void> _openStore(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      try {
        if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
      } catch (_) {
        // Lanjut salin tautan di bawah.
      }
    }
    await _copy(url, 'Tidak bisa membuka toko. Tautan disalin.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title, overflow: TextOverflow.ellipsis),
      ),
      body: FutureBuilder<Part>(
        future: _future,
        builder: (context, snapshot) {
          // Saat tarik-ulang, data lama tetap tampil sampai yang baru datang.
          final loading = snapshot.connectionState != ConnectionState.done;
          if (loading && !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!loading && snapshot.hasError) {
            return Center(
              child: PartsMessage(
                icon: Icons.cloud_off_outlined,
                message: 'Gagal memuat detail suku cadang.',
                actionLabel: 'Coba lagi',
                onAction: _reload,
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: _PartDetail(
              part: snapshot.requireData,
              onCopy: _copy,
              onOpenStore: _openStore,
            ),
          );
        },
      ),
    );
  }
}

class _PartDetail extends StatelessWidget {
  const _PartDetail({
    required this.part,
    required this.onCopy,
    required this.onOpenStore,
  });

  final Part part;
  final void Function(String text, String message) onCopy;
  final void Function(String url) onOpenStore;

  String get _priceSummary {
    final sources = part.sources;
    if (sources.isEmpty) return 'Harga belum tersedia.';
    final prices = [
      for (final s in sources)
        if (s.price != null) s.price!,
    ];
    if (prices.isEmpty) return 'Harga dan kontak penjual cuma buat member.';
    final low = prices.reduce((a, b) => a < b ? a : b);
    final high = prices.reduce((a, b) => a > b ? a : b);
    if (low == high) {
      return 'Harga ${formatRupiah(low)} dari ${sources.length} toko';
    }
    return 'Kisaran ${formatRupiah(low)} sampai ${formatRupiah(high)} '
        'dari ${sources.length} toko';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: AppColors.muted);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: AspectRatio(
              aspectRatio: 1,
              child: PartThumbnail(
                imageUrl: part.imageUrl,
                height: double.infinity,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: CategoryBadge(part.categoryLabel),
        ),
        const SizedBox(height: 8),
        Text(part.name, style: text.headlineSmall),
        if (part.partNumber.isNotEmpty)
          Tooltip(
            message: 'Ketuk untuk menyalin',
            child: InkWell(
              borderRadius: BorderRadius.circular(4),
              onTap: () => onCopy(part.partNumber, 'Nomor part disalin'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    const Icon(
                      Icons.inventory_2_outlined,
                      size: 16,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Nomor part: ${part.partNumber}',
                        style: muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (part.description.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(part.description, style: text.bodyLarge),
        ],
        const SizedBox(height: 12),
        Text(
          _priceSummary,
          style: text.titleMedium?.copyWith(color: AppColors.ink),
        ),
        const SizedBox(height: 24),
        Text('Cocok untuk perangkat', style: text.titleLarge),
        const SizedBox(height: 8),
        if (part.compatibilities.isEmpty)
          Text('Belum ada perangkat yang dicatat.', style: muted)
        else
          for (final c in part.compatibilities) _DeviceCard(compatibility: c),
        const SizedBox(height: 24),
        Text('Tempat beli', style: text.titleLarge),
        const SizedBox(height: 8),
        if (part.sources.isEmpty)
          Text(
            'Belum ada toko yang terdaftar buat suku cadang ini.',
            style: muted,
          )
        else ...[
          const InfoNote(
            'Harga bisa berubah, cek lagi di toko sebelum membeli.',
          ),
          const SizedBox(height: 8),
          for (final s in part.sources)
            _SourceCard(source: s, onOpen: onOpenStore),
        ],
      ],
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.compatibility});

  final PartCompatibility compatibility;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final note = compatibility.note;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.blue50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.smartphone_outlined,
                size: 28,
                color: AppColors.blue300,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(compatibility.deviceName, style: text.titleMedium),
                  if (note.isNotEmpty)
                    Text(
                      note,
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
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({required this.source, required this.onOpen});

  final PartSource source;
  final void Function(String url) onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: AppColors.muted);
    final checked = source.lastChecked;
    final stale =
        checked != null &&
        DateTime.now().difference(checked).inDays > _staleDays;
    final contact = source.contact ?? '';
    final price = source.price;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(source.vendorName, style: text.titleMedium),
            if (source.city.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.place_outlined,
                    size: 16,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 4),
                  Expanded(child: Text(source.city, style: muted)),
                ],
              ),
            ],
            const SizedBox(height: 8),
            // Tamu tidak menerima harga dari API.
            if (price != null)
              Text(
                formatRupiah(price),
                style: text.titleMedium?.copyWith(color: AppColors.ink),
              )
            else
              Text(
                'Masuk untuk lihat harga',
                style: text.bodyMedium?.copyWith(color: AppColors.blue600),
              ),
            if (contact.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Kontak: $contact', style: muted),
            ],
            if (checked != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      'Dicek ${daysAgo(checked).toLowerCase()}',
                      style: muted,
                    ),
                  ),
                  if (stale)
                    const Tooltip(
                      message:
                          'Data lebih dari $_staleDays hari, '
                          'mungkin sudah berubah',
                      child: Padding(
                        padding: EdgeInsets.only(left: 4),
                        child: Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                ],
              ),
            ],
            if (source.url.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => onOpen(source.url),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text('Kunjungi toko'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
