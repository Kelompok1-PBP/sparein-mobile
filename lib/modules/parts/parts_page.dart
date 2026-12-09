import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/sign_in_page.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';
import 'package:sparein_mobile/core/widgets/info_note.dart';
import 'package:sparein_mobile/core/widgets/page_header.dart';
import 'package:sparein_mobile/core/widgets/sparein_app_bar.dart';
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/modules/parts/models/part.dart';
import 'package:sparein_mobile/modules/parts/part_detail_page.dart';
import 'package:sparein_mobile/modules/parts/part_form_page.dart';
import 'package:sparein_mobile/modules/parts/parts_service.dart';
import 'package:sparein_mobile/modules/parts/widgets/parts_widgets.dart';

/// M4 Parts: direktori suku cadang dari `/api/v1/parts/`.
class PartsPage extends StatefulWidget {
  const PartsPage({super.key, this.service});

  /// Bisa diganti di test, default-nya memanggil web service Django.
  final PartsService? service;

  @override
  State<PartsPage> createState() => _PartsPageState();
}

class _PartsPageState extends State<PartsPage> {
  late final PartsService _service = widget.service ?? PartsService();
  final _search = TextEditingController();
  String _query = '';
  String? _category;
  late Future<List<Part>> _future;

  bool get _filtered => _query.isNotEmpty || _category != null;

  @override
  void initState() {
    super.initState();
    _future = _load();
    // login atau keluar dari tab lain juga harus mengubah harga yang tampil
    _auth.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _search.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    if (mounted) _reload();
  }

  Future<List<Part>> _load() =>
      _service.fetchParts(q: _query, category: _category);

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  Future<void> _refresh() async {
    final future = _load();
    setState(() {
      _future = future;
    });
    try {
      await future;
    } catch (_) {
      // Error-nya ditampilkan FutureBuilder.
    }
  }

  void _submitSearch(String value) {
    _query = value.trim();
    _reload();
  }

  void _clearSearch() {
    _search.clear();
    if (_query.isEmpty) return;
    _query = '';
    _reload();
  }

  void _toggleCategory(String value) {
    _category = _category == value ? null : value;
    _reload();
  }

  void _resetFilters() {
    _search.clear();
    _query = '';
    _category = null;
    _reload();
  }

  void _openDetail(Part part) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PartDetailPage(
          slug: part.slug,
          title: part.name,
          service: _service,
        ),
      ),
    );
  }

  AuthState get _auth => _service.auth;

  /// Buka halaman masuk. `true` kalau berhasil. Daftar dimuat ulang lewat
  /// [_onAuthChanged] supaya harga untuk member ikut tampil.
  Future<bool> _login() async {
    final signedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SignInPage(service: _service.authService),
      ),
    );
    return mounted && signedIn == true;
  }

  Future<void> _logout() async {
    final messenger = ScaffoldMessenger.of(context);
    await _service.authService.logout();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Sudah keluar.')));
  }

  Future<void> _openForm() async {
    if (!_auth.isLoggedIn && !await _login()) return;
    if (!mounted) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PartFormPage(service: _service)),
    );
    if (!mounted) return;
    if (saved == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SpareinAppBar(),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Part>>(
          future: _future,
          builder: _buildResults,
        ),
      ),
    );
  }

  /// Judul, tombol, cari, dan chip ikut digulir bareng daftar, kayak di Figma.
  Widget _buildTop() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: 'Suku Cadang',
          subtitle: 'Cek suku cadang yang cocok dan toko yang menjualnya.',
          // tetap di sini karena login ulang perlu muat ulang harga
          trailing: ListenableBuilder(
            listenable: _auth,
            builder: (context, _) => _auth.isLoggedIn
                ? IconButton(
                    tooltip: 'Keluar (${_auth.username})',
                    icon: const Icon(Icons.logout),
                    onPressed: _logout,
                  )
                : IconButton(
                    tooltip: 'Masuk',
                    icon: const Icon(Icons.login),
                    onPressed: _login,
                  ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _openForm,
              icon: const Icon(Icons.add),
              label: const Text('Tambah'),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _search,
            builder: (context, value, child) => TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: _submitSearch,
              decoration: InputDecoration(
                hintText: 'Cari nama atau nomor part',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: value.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.close),
                        onPressed: _clearSearch,
                      ),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final entry in partCategories.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(entry.value),
                    selected: _category == entry.key,
                    onSelected: (_) => _toggleCategory(entry.key),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResults(
    BuildContext context,
    AsyncSnapshot<List<Part>> snapshot,
  ) {
    final loading = snapshot.connectionState != ConnectionState.done;
    if (loading && !snapshot.hasData) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _buildTop(),
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }
    if (snapshot.hasError) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _buildTop(),
          PartsMessage(
            icon: Icons.cloud_off_outlined,
            message:
                'Gagal memuat suku cadang.\nPeriksa koneksi lalu coba lagi.',
            actionLabel: 'Coba lagi',
            onAction: _reload,
          ),
        ],
      );
    }
    final parts = snapshot.data ?? const <Part>[];
    if (parts.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _buildTop(),
          PartsMessage(
            icon: Icons.inbox_outlined,
            message: _filtered
                ? 'Belum ada suku cadang yang cocok.'
                : 'Belum ada suku cadang terdaftar.',
            actionLabel: _filtered ? 'Reset filter' : null,
            onAction: _filtered ? _resetFilters : null,
          ),
        ],
      );
    }
    return Stack(
      children: [
        ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: parts.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTop(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const InfoNote(
                          'Sparein tidak berjualan. Kami hanya menunjukkan toko '
                          'yang menjual.',
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Ada ${parts.length} suku cadang',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }
            final part = parts[i - 1];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _PartCard(part: part, onTap: () => _openDetail(part)),
            );
          },
        ),
        if (loading) const LinearProgressIndicator(minHeight: 2),
      ],
    );
  }
}

/// Tamu tidak menerima harga dari API, padahal tokonya ada.
bool _priceHidden(Part part) =>
    part.sourceCount > 0 && part.lowestPrice == null;

String _priceSummary(Part part) {
  if (part.sourceCount == 0) return 'Harga belum tersedia';
  if (_priceHidden(part)) return 'Masuk untuk lihat harga';
  return 'Mulai ${formatRupiah(part.lowestPrice!)}';
}

class _PartCard extends StatelessWidget {
  const _PartCard({required this.part, required this.onTap});

  final Part part;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final fits = part.compatibilities.length;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PartThumbnail(imageUrl: part.imageUrl, height: 160),
              const SizedBox(height: 12),
              Text(part.name, style: text.titleMedium),
              if (part.partNumber.isNotEmpty)
                Text(
                  part.partNumber,
                  style: text.bodyMedium?.copyWith(color: AppColors.muted),
                ),
              const SizedBox(height: 6),
              CategoryBadge(part.categoryLabel),
              if (fits > 0) ...[
                const SizedBox(height: 6),
                Text(
                  'Cocok untuk $fits perangkat',
                  style: text.bodyMedium?.copyWith(color: AppColors.muted),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                _priceSummary(part),
                style: _priceHidden(part)
                    ? text.bodyMedium?.copyWith(color: AppColors.blue600)
                    : text.titleMedium?.copyWith(fontSize: 15),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
