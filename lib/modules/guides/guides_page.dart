import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/auth_service.dart';
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/auth/sign_in_page.dart';
import 'package:sparein_mobile/core/widgets/page_header.dart';
import 'package:sparein_mobile/core/widgets/sparein_app_bar.dart';
import 'package:sparein_mobile/core/config/api_config.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/guides/guide_bookmarks.dart';
import 'package:sparein_mobile/modules/guides/guide_catalog_card.dart';
import 'package:sparein_mobile/modules/guides/guide_detail_page.dart';
import 'package:sparein_mobile/modules/guides/guide_editor_page.dart';
import 'package:sparein_mobile/modules/guides/guide_saved_page.dart';
import 'package:sparein_mobile/modules/guides/guide_session.dart';
import 'package:sparein_mobile/modules/guides/guide_widgets.dart';
import 'package:sparein_mobile/modules/guides/repair_guide.dart';
import 'package:sparein_mobile/modules/journal/journal_form_page.dart';
import 'package:sparein_mobile/modules/journal/journal_models.dart';
import 'package:sparein_mobile/modules/journal/journal_service.dart';
import 'package:url_launcher/url_launcher.dart';

class GuidesPage extends StatefulWidget {
  const GuidesPage({
    super.key,
    this.apiClient,
    this.auth,
    this.authService,
    this.journalService,
    this.session,
    this.bookmarks,
  });

  final ApiClient? apiClient;

  /// Diisi pas test, default-nya [AuthState.instance].
  final AuthState? auth;

  /// Diisi pas test, default-nya [AuthService] dengan [auth].
  final AuthService? authService;

  /// Diisi pas test, default-nya [JournalService] dengan token [auth].
  final JournalService? journalService;

  /// Diisi pas test, default-nya sesi web baru ke [ApiConfig.baseUrl].
  final GuideSession? session;

  /// Diisi pas test, default-nya simpanan di folder aplikasi.
  final GuideBookmarks? bookmarks;

  @override
  State<GuidesPage> createState() => _GuidesPageState();
}

class _GuidesPageState extends State<GuidesPage> {
  static const _endpoint = String.fromEnvironment(
    'GUIDES_API_PATH',
    defaultValue: '/api/guides/',
  );

  final _search = TextEditingController();
  late final _bookmarks = widget.bookmarks ?? GuideBookmarks();
  late final GuideSession _session;
  late final ApiClient _api;
  Future<List<RepairGuide>>? _guides;
  _GuideFilters _filters = const _GuideFilters();
  Set<int> _saved = {};
  bool _changingBookmark = false;

  @override
  void initState() {
    super.initState();
    _session =
        widget.session ??
        GuideSession(
          http.Client(),
          baseUrl: widget.apiClient?.baseUrl ?? ApiConfig.baseUrl,
        );
    _api = widget.apiClient ?? ApiClient(client: _session);
    // login dari mana pun ikut membuka sesi web panduan dengan akun yang sama
    _auth.addCredentialHook(_openSession);
    _auth.addListener(_onAuthChanged);
  }

  AuthState get _auth => widget.auth ?? AuthState.instance;

  AuthService get _authService =>
      widget.authService ?? AuthService(auth: _auth);

  Future<void> _openSession(String username, String password) async {
    await _session.signIn(username, password);
    // simpanan dimuat di belakang supaya tombol Masuk tidak ikut menunggu
    unawaited(_loadSaved());
  }

  Future<void> _loadSaved() async {
    try {
      final saved = await _bookmarks.get(_session.bookmarkAccount!);
      if (mounted) setState(() => _saved = saved);
    } catch (_) {
      _notice('Simpanan di perangkat belum dapat dimuat.');
    }
    if (mounted) _reload();
  }

  void _onAuthChanged() {
    if (!_auth.isLoggedIn && _session.signedIn) _signOut();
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
    _auth.removeCredentialHook(_openSession);
    _auth.removeListener(_onAuthChanged);
    _search.dispose();
    _session.close();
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
    setState(() {
      _guides = request;
    });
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
        data: guideTheme(context),
        child: _FilterSheet(guides: guides, initialFilters: _filters),
      ),
    );
    if (mounted && selected != null) {
      setState(() => _filters = selected);
    }
  }

  void _notice(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _openSite(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Tampilkan pesan yang sama saat peramban tidak tersedia.
    }
    _notice('Halaman Sparein tidak dapat dibuka.');
  }

  Future<bool> _ensureSignedIn({String next = '/guides/'}) async {
    if (_session.signedIn) return true;
    if (kIsWeb) {
      await _openSite(_session.link('/accounts/login/', {'next': next}));
      return false;
    }
    final signedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => SignInPage(service: _authService)),
    );
    if (!mounted || signedIn != true) return false;
    if (!_session.signedIn) {
      _notice('Sudah masuk, tapi sesi panduan belum terbuka. Coba lagi.');
      return false;
    }
    return true;
  }

  /// Catat perbaikan dari panduan ini lewat form Jurnal di aplikasi,
  /// panduan dan perangkatnya langsung terisi.
  Future<void> _openJournal(String slug) async {
    if (!_auth.isLoggedIn) {
      final signedIn = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => SignInPage(service: _authService)),
      );
      if (signedIn != true || !mounted || !_auth.isLoggedIn) return;
    }
    final saved = await Navigator.of(context).push<RepairLogItem>(
      MaterialPageRoute(
        builder: (_) => JournalFormPage(
          service:
              widget.journalService ??
              JournalService(
                headersProvider: () => {
                  if (_auth.token != null)
                    'Authorization': 'Token ${_auth.token}',
                },
              ),
          initialGuideSlug: slug,
        ),
      ),
    );
    if (saved != null) _notice('Perbaikan tercatat di Jurnal.');
  }

  /// Keluar dari akun di semua modul, sesi panduan ikut ditutup.
  Future<void> _signOutEverywhere() async {
    await _authService.logout();
    if (_session.signedIn) await _signOut();
  }

  Future<void> _signOut() async {
    try {
      await _session.signOut();
    } catch (_) {
      // Sesi perangkat tetap ditutup oleh GuideSession.
    }
    if (!mounted) return;
    setState(() {
      _saved = {};
      _guides = _loadGuides();
    });
  }

  Future<bool?> _toggleBookmark(int id) async {
    if (_changingBookmark) return null;
    _changingBookmark = true;
    try {
      if (!await _ensureSignedIn() || !mounted) return null;
      final saved = {..._saved};
      final selected = !saved.remove(id);
      if (selected) saved.add(id);
      await _bookmarks.set(_session.bookmarkAccount!, saved);
      if (mounted) setState(() => _saved = saved);
      return selected;
    } catch (_) {
      _notice('Perubahan simpanan gagal disimpan di perangkat.');
      return null;
    } finally {
      _changingBookmark = false;
    }
  }

  Future<void> _openSaved() async {
    if (!await _ensureSignedIn() || !mounted) return;
    try {
      final guides = await _guides ?? <RepairGuide>[];
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => GuideSavedPage(
            guides: guides,
            isSaved: (id) => _saved.contains(id),
            open: _openGuide,
            remove: _toggleBookmark,
          ),
        ),
      );
    } catch (_) {
      _notice('Daftar panduan tersimpan gagal dimuat.');
    }
  }

  Future<void> _openEditor() async {
    if (!await _ensureSignedIn(next: '/guides/create/') || !mounted) return;
    final id = await Navigator.of(context).push<int>(
      MaterialPageRoute(builder: (_) => GuideEditorPage(session: _session)),
    );
    if (id == null || !mounted) return;
    _notice('Panduan berhasil disimpan.');
    await _reload();
    try {
      final guides = await _guides;
      final created = guides?.where((guide) => guide.id == id).firstOrNull;
      if (mounted && created != null) await _openGuide(created);
    } catch (_) {
      // Simpan sudah berhasil. Tampilan katalog menyediakan aksi coba lagi.
    }
  }

  Future<void> _openGuide(RepairGuide guide) {
    FocusScope.of(context).unfocus();
    final slug = guide.slug;
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => GuideDetailPage(
          guide: guide,
          saved: _saved.contains(guide.id),
          toggleSaved: () => _toggleBookmark(guide.id),
          loadWebInfo: () => _session.loadWebInfo(guide.webPath),
          openParts: (path) => _openSite(_session.link(path)),
          openJournal: slug == null ? null : () => _openJournal(slug),
          openWebGuide: guide.webPath == null
              ? null
              : () => _openSite(_session.link(guide.webPath!)),
          signIn: () async {
            if (!await _ensureSignedIn(next: guide.webPath ?? '/guides/')) {
              return null;
            }
            try {
              final guides = await _guides;
              return guides?.where((item) => item.id == guide.id).firstOrNull;
            } catch (_) {
              _notice('Panduan gagal dimuat ulang.');
              return null;
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = guideTheme(context);
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: const SpareinAppBar(),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              title: 'Panduan Perbaikan',
              subtitle:
                  'Langkah demi langkah untuk memperbaiki barangmu sendiri.',
              trailing: PopupMenuButton<String>(
                tooltip: 'Menu panduan',
                onSelected: (value) {
                  if (value == 'saved') _openSaved();
                  if (value == 'import') {
                    _openSite(_session.link('/guides/import/'));
                  }
                  if (value == 'signin') _ensureSignedIn();
                  if (value == 'signout') _signOutEverywhere();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'saved',
                    child: Text('Panduan tersimpan'),
                  ),
                  const PopupMenuItem(
                    value: 'import',
                    child: Text('Impor dari iFixit'),
                  ),
                  if (_session.signedIn)
                    const PopupMenuItem(
                      value: 'signout',
                      child: Text('Keluar dari akun'),
                    )
                  else
                    const PopupMenuItem(
                      value: 'signin',
                      child: Text('Masuk ke Sparein'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: _guides == null
                  ? const SizedBox.shrink()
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
          ],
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
    final device = guides
        .where((guide) => guide.deviceId == _filters.device)
        .firstOrNull;
    final difficulty = _filters.difficulty;
    final minutes = _filters.maxMinutes;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 660),
        child: RefreshIndicator(
          onRefresh: _reload,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton.icon(
                        onPressed: _openEditor,
                        icon: const Icon(Icons.add),
                        label: const Text('Tulis panduan'),
                      ),
                      const SizedBox(height: 6),
                      OutlinedButton.icon(
                        onPressed: guides.isEmpty
                            ? null
                            : () => _showFilters(guides),
                        icon: const Icon(Icons.tune),
                        label: Text(
                          _filters.count == 0
                              ? 'Filter'
                              : 'Filter (${_filters.count})',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Cari judul atau perangkat',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _search.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Hapus pencarian',
                                  onPressed: () => setState(_search.clear),
                                  icon: const Icon(Icons.close),
                                ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          'Menampilkan ${filtered.length} panduan',
                          style: theme.textTheme.labelLarge,
                        ),
                      ),
                      if (_filters.count != 0)
                        Wrap(
                          spacing: 8,
                          children: [
                            if (_filters.device != null)
                              InputChip(
                                label: Text(
                                  device?.deviceName ?? 'Perangkat dipilih',
                                ),
                                onDeleted: () => setState(
                                  () => _filters = _GuideFilters(
                                    difficulty: difficulty,
                                    maxMinutes: minutes,
                                  ),
                                ),
                              ),
                            if (difficulty != null)
                              InputChip(
                                label: Text(difficulty.label),
                                onDeleted: () => setState(
                                  () => _filters = _GuideFilters(
                                    device: _filters.device,
                                    maxMinutes: minutes,
                                  ),
                                ),
                              ),
                            if (minutes != null)
                              InputChip(
                                label: Text('Maksimal $minutes menit'),
                                onDeleted: () => setState(
                                  () => _filters = _GuideFilters(
                                    device: _filters.device,
                                    difficulty: difficulty,
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ],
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
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  sliver: SliverList.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final guide = filtered[index];
                      return GuideCatalogCard(
                        key: ValueKey(guide.id),
                        guide: guide,
                        saved: _saved.contains(guide.id),
                        open: () => _openGuide(guide),
                        toggleSaved: () => _toggleBookmark(guide.id),
                      );
                    },
                  ),
                ),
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
