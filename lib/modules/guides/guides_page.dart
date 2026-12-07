import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/guides/guide_detail_page.dart';
import 'package:sparein_mobile/modules/guides/guide_widgets.dart';
import 'package:sparein_mobile/modules/guides/repair_guide.dart';

class GuidesPage extends StatefulWidget {
  const GuidesPage({super.key, this.apiClient});

  final ApiClient? apiClient;

  @override
  State<GuidesPage> createState() => _GuidesPageState();
}

class _GuidesPageState extends State<GuidesPage> {
  static const _endpoint = String.fromEnvironment(
    'GUIDES_API_PATH',
    defaultValue: '/api/guides/',
  );

  final _search = TextEditingController();
  late final http.Client? _ownedClient;
  late final ApiClient _api;
  Future<List<RepairGuide>>? _guides;
  _GuideFilters _filters = const _GuideFilters();

  @override
  void initState() {
    super.initState();
    _ownedClient = widget.apiClient == null ? http.Client() : null;
    _api = widget.apiClient ?? ApiClient(client: _ownedClient);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_guides == null && Visibility.of(context)) {
      _guides = _loadGuides();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _ownedClient?.close();
    super.dispose();
  }

  Future<List<RepairGuide>> _loadGuides() async {
    final response = await _api
        .getJson(_endpoint)
        .timeout(const Duration(seconds: 12));
    if (response is! Map<String, dynamic> || response['results'] is! List) {
      throw const FormatException('Respons daftar panduan tidak valid');
    }
    return (response['results'] as List<dynamic>)
        .map((item) => RepairGuide.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> _reload() async {
    final request = _loadGuides();
    setState(() => _guides = request);
    // FutureBuilder menampilkan kegagalan, termasuk saat tarik untuk memuat ulang.
    await request.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );
  }

  void _resetSearchAndFilters() {
    setState(() {
      _search.clear();
      _filters = const _GuideFilters();
    });
  }

  Future<void> _showFilters(List<RepairGuide> guides) async {
    final selected = await showModalBottomSheet<_GuideFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => Theme(
        data: _guideTheme(context),
        child: _FilterSheet(guides: guides, initialFilters: _filters),
      ),
    );
    if (mounted && selected != null) {
      setState(() => _filters = selected);
    }
  }

  ThemeData _guideTheme(BuildContext context) {
    final theme = Theme.of(context);
    return theme.copyWith(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF1581EE),
        brightness: theme.brightness,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = _guideTheme(context);
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Panduan Perbaikan')),
        backgroundColor: theme.colorScheme.surfaceContainerLowest,
        body: _guides == null
            ? null
            : FutureBuilder<List<RepairGuide>>(
                future: _guides,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _GuideStatus(
                      icon: Icons.cloud_off_outlined,
                      title: 'Panduan gagal dimuat',
                      message: 'Periksa koneksi, lalu coba lagi.',
                      action: FilledButton.tonal(
                        onPressed: _reload,
                        child: const Text('Coba lagi'),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Memuat panduan',
                      ),
                    );
                  }
                  return _buildCatalog(context, snapshot.requireData);
                },
              ),
      ),
    );
  }

  Widget _buildCatalog(BuildContext context, List<RepairGuide> guides) {
    final theme = Theme.of(context);
    final query = _search.text.trim().toLowerCase();
    final filtered = guides.where((guide) {
      return _filters.matches(guide) &&
          (guide.title.toLowerCase().contains(query) ||
              guide.deviceName.toLowerCase().contains(query) ||
              guide.summary.toLowerCase().contains(query));
    }).toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: RefreshIndicator(
          onRefresh: _reload,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                sliver: SliverToBoxAdapter(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cari panduan perangkat',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _search,
                                  onChanged: (_) => setState(() {}),
                                  textInputAction: TextInputAction.search,
                                  decoration: InputDecoration(
                                    hintText: 'Judul atau perangkat',
                                    prefixIcon: const Icon(Icons.search),
                                    suffixIcon: _search.text.isEmpty
                                        ? null
                                        : IconButton(
                                            tooltip: 'Hapus pencarian',
                                            onPressed: () =>
                                                setState(_search.clear),
                                            icon: const Icon(Icons.close),
                                          ),
                                    filled: true,
                                    fillColor: theme.colorScheme.surface,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filled(
                                tooltip: 'Filter panduan',
                                onPressed: guides.isEmpty
                                    ? null
                                    : () => _showFilters(guides),
                                icon: Badge.count(
                                  count: _filters.count,
                                  isLabelVisible: _filters.count > 0,
                                  child: const Icon(Icons.tune),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (filtered.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _GuideStatus(
                    icon: guides.isEmpty
                        ? Icons.menu_book_outlined
                        : Icons.search_off,
                    title: guides.isEmpty
                        ? 'Belum ada panduan'
                        : 'Panduan tidak ditemukan',
                    message: guides.isEmpty
                        ? 'Tarik ke bawah untuk memuat ulang.'
                        : 'Coba kata kunci atau filter lain.',
                    action: guides.isEmpty
                        ? null
                        : TextButton(
                            onPressed: _resetSearchAndFilters,
                            child: const Text(
                              'Atur ulang pencarian dan filter',
                            ),
                          ),
                  ),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  sliver: SliverToBoxAdapter(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        '${filtered.length} panduan',
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  sliver: SliverList.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final guide = filtered[index];
                      return _GuideCard(
                        key: ValueKey(guide.id),
                        guide: guide,
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) => Theme(
                                data: theme,
                                child: GuideDetailPage(guide: guide),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({super.key, required this.guide, required this.onTap});

  final RepairGuide guide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: theme.colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox.square(
                      dimension: 54,
                      child: GuideImage(
                        url: guide.deviceImageUrl,
                        icon: Icons.devices_other_outlined,
                        iconSize: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          guide.deviceName,
                          style: theme.textTheme.labelMedium,
                        ),
                        Text(guide.title, style: theme.textTheme.titleMedium),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              if (guide.summary.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  guide.summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              GuideFacts(guide: guide),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideStatus extends StatelessWidget {
  const _GuideStatus({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(message, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      ),
    );
  }
}

class _GuideFilters {
  const _GuideFilters({this.device, this.difficulty, this.maxMinutes});

  final int? device;
  final GuideDifficulty? difficulty;
  final int? maxMinutes;

  int get count => [device, difficulty, maxMinutes].nonNulls.length;

  bool matches(RepairGuide guide) {
    return (device == null || device == guide.deviceId) &&
        (difficulty == null || difficulty == guide.difficulty) &&
        (maxMinutes == null || guide.minutes <= maxMinutes!);
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.guides, required this.initialFilters});

  final List<RepairGuide> guides;
  final _GuideFilters initialFilters;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final _devices = {
    for (final guide in widget.guides) guide.deviceId: guide.deviceName,
  }.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
  late int? _device =
      _devices.any((entry) => entry.key == widget.initialFilters.device)
      ? widget.initialFilters.device
      : null;
  late GuideDifficulty? _difficulty = widget.initialFilters.difficulty;
  late int? _maxMinutes = widget.initialFilters.maxMinutes;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Filter panduan',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: _device,
              decoration: const InputDecoration(labelText: 'Perangkat'),
              items: [
                const DropdownMenuItem(child: Text('Semua perangkat')),
                for (final device in _devices)
                  DropdownMenuItem(
                    value: device.key,
                    child: Text(device.value),
                  ),
              ],
              onChanged: (value) => _device = value,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<GuideDifficulty>(
              isExpanded: true,
              initialValue: _difficulty,
              decoration: const InputDecoration(labelText: 'Kesulitan'),
              items: [
                const DropdownMenuItem(child: Text('Semua kesulitan')),
                for (final difficulty in GuideDifficulty.values)
                  DropdownMenuItem(
                    value: difficulty,
                    child: Text(difficulty.label),
                  ),
              ],
              onChanged: (value) => _difficulty = value,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: _maxMinutes,
              decoration: const InputDecoration(labelText: 'Durasi maksimum'),
              items: const [
                DropdownMenuItem(child: Text('Semua durasi')),
                DropdownMenuItem(value: 30, child: Text('30 menit')),
                DropdownMenuItem(value: 60, child: Text('1 jam')),
                DropdownMenuItem(value: 120, child: Text('2 jam')),
              ],
              onChanged: (value) => _maxMinutes = value,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(
                context,
                _GuideFilters(
                  device: _device,
                  difficulty: _difficulty,
                  maxMinutes: _maxMinutes,
                ),
              ),
              child: const Text('Terapkan filter'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, const _GuideFilters()),
              child: const Text('Hapus semua filter'),
            ),
          ],
        ),
      ),
    );
  }
}
