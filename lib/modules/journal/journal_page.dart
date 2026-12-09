import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/auth/register_page.dart';
import 'package:sparein_mobile/core/auth/sign_in_page.dart';
import 'package:sparein_mobile/core/widgets/page_header.dart';
import 'package:sparein_mobile/core/widgets/sparein_app_bar.dart';
import 'package:sparein_mobile/modules/journal/journal_detail_page.dart';
import 'package:sparein_mobile/modules/journal/journal_form_page.dart';
import 'package:sparein_mobile/modules/journal/journal_formatting.dart';
import 'package:sparein_mobile/modules/journal/journal_models.dart';
import 'package:sparein_mobile/modules/journal/journal_service.dart';
import 'package:sparein_mobile/modules/journal/journal_theme.dart';
import 'package:sparein_mobile/modules/journal/journal_widgets.dart';

class JournalPage extends StatefulWidget {
  const JournalPage({super.key, this.service});

  final JournalService? service;

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  static const int _pageSize = 12;

  late final JournalService _service = widget.service ?? JournalService();

  bool _loading = true;
  bool _loadingLogs = false;
  String? _errorMessage;
  JournalSummary? _summary;
  PaginatedLogs? _logs;
  String _activeStatus = '';
  int _page = 1;
  bool _showHowCalculated = false;

  @override
  void initState() {
    super.initState();
    AuthState.instance.addListener(_onAuthChanged);
    _loadAll();
  }

  bool _visible = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // tab lain bisa menambah catatan (misalnya dari panduan), jadi muat ulang
    // tiap kali tab Jurnal dibuka lagi
    final visible = Visibility.of(context);
    if (visible && !_visible && !_loading) _loadAll();
    _visible = visible;
  }

  @override
  void dispose() {
    AuthState.instance.removeListener(_onAuthChanged);
    super.dispose();
  }

  // habis masuk/keluar lewat menu akun, ringkasan dan daftar perlu dimuat ulang
  void _onAuthChanged() {
    _activeStatus = '';
    _page = 1;
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final summary = await _service.fetchSummary();
      PaginatedLogs? logs;
      if (!summary.isVisitor) {
        logs = await _service.fetchLogs(status: _activeStatus, page: _page);
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _summary = summary;
        _logs = logs;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _errorMessage = 'Gagal memuat jurnal perbaikan.';
      });
    }
  }

  Future<void> _loadLogs({String? status, int? page}) async {
    final targetStatus = status ?? _activeStatus;
    final targetPage = page ?? _page;
    setState(() {
      _activeStatus = targetStatus;
      _page = targetPage;
      _loadingLogs = true;
    });
    try {
      final logs = await _service.fetchLogs(
        status: targetStatus,
        page: targetPage,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _logs = logs;
        _loadingLogs = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _loadingLogs = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memuat daftar catatan.')),
      );
    }
  }

  Future<void> _openCreate() async {
    final created = await Navigator.of(context).push<RepairLogItem>(
      MaterialPageRoute(builder: (_) => JournalFormPage(service: _service)),
    );
    if (created != null && mounted) {
      final impact = created.impact;
      final message = impact == null
          ? 'Catatan tersimpan.'
          : 'Catatan tersimpan. Kamu baru saja menyelamatkan '
                '${formatKg(impact.wasteAvoidedKg)} limbah!';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      await _loadAll();
    }
  }

  Future<void> _openEdit(RepairLogItem log) async {
    final updated = await Navigator.of(context).push<RepairLogItem>(
      MaterialPageRoute(
        builder: (_) => JournalFormPage(service: _service, existing: log),
      ),
    );
    if (updated != null && mounted) {
      final impact = updated.impact;
      final message = impact == null
          ? 'Catatan tersimpan.'
          : 'Catatan tersimpan. Kamu baru saja menyelamatkan '
                '${formatKg(impact.wasteAvoidedKg)} limbah!';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      await _loadAll();
    }
  }

  Future<void> _openDetail(RepairLogItem log) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => JournalDetailPage(initialLog: log, service: _service),
      ),
    );
    if (changed == true && mounted) {
      await _loadAll();
    }
  }

  Future<void> _changeStatus(RepairLogItem log, RepairStatus nextStatus) async {
    try {
      final res = await _service.updateStatus(log.id, nextStatus);
      if (!mounted) {
        return;
      }
      setState(() {
        if (_summary != null) {
          _summary = JournalSummary(
            summary: res.summary,
            site: _summary!.site,
            byStatus: res.byStatus,
          );
        }
        if (_logs != null) {
          final updated =
              [
                    for (final item in _logs!.results)
                      if (item.id == res.log.id) res.log else item,
                  ]
                  .where(
                    (item) =>
                        _activeStatus.isEmpty ||
                        item.status.value == _activeStatus,
                  )
                  .toList();
          _logs = PaginatedLogs(
            count: _activeStatus.isEmpty
                ? _logs!.count
                : res.byStatus[_activeStatus] ?? updated.length,
            hasNext: _logs!.hasNext,
            hasPrevious: _logs!.hasPrevious,
            results: updated,
          );
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status diubah jadi ${res.log.status.label}.')),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status gagal diubah. Coba lagi.')),
      );
    }
  }

  Future<void> _deleteLog(RepairLogItem log) async {
    final confirmed = await showDeleteJournalDialog(context, log);
    if (!confirmed || !mounted) {
      return;
    }
    try {
      await _service.deleteLog(log.id);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Catatan dihapus.')));
      await _loadAll();
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Gagal menghapus catatan.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    // jurnal kosong sudah punya tombol Tambah catatan sendiri
    final showFab =
        summary != null && !summary.isVisitor && summary.totalLogs > 0;

    return Scaffold(
      backgroundColor: JournalColors.surface,
      appBar: const SpareinAppBar(),
      floatingActionButton: showFab
          ? FloatingActionButton(
              onPressed: _openCreate,
              backgroundColor: JournalColors.blue500,
              foregroundColor: JournalColors.white,
              tooltip: 'Tambah catatan',
              child: const Icon(Icons.add),
            )
          : null,
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return ListView(
        children: [
          _header(_defaultSubtitle),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }
    if (_errorMessage != null || _summary == null) {
      return ListView(
        children: [
          _header(_defaultSubtitle),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  _errorMessage ?? 'Gagal memuat jurnal perbaikan.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _loadAll,
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final summary = _summary!;
    if (summary.isVisitor) {
      return RefreshIndicator(
        onRefresh: _loadAll,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            _header(
              'Dampak nyata dari perbaikan yang dicatat komunitas Sparein.',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  JournalImpactTiles(stats: summary.site),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: JournalColors.white,
                      border: Border.all(color: JournalColors.blue200),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Catat perbaikanmu sendiri',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: JournalColors.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Masuk untuk menyimpan riwayat perbaikan dan melihat berapa '
                          'limbah elektronik yang kamu hindari.',
                          style: TextStyle(
                            fontSize: 14,
                            height: 20 / 14,
                            color: JournalColors.muted,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton(
                              onPressed: () => _openAuth(register: false),
                              child: const Text('Masuk'),
                            ),
                            OutlinedButton(
                              onPressed: () => _openAuth(register: true),
                              child: const Text('Daftar'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final logs = _logs;
    final totalPages = logs == null || logs.count == 0
        ? 1
        : (logs.count + _pageSize - 1) ~/ _pageSize;

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 88),
        children: [
          _header('Catatan semua perbaikan yang kamu kerjakan.'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                JournalImpactTiles(
                  stats: summary.summary!,
                  totalNotes: summary.totalLogs,
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => setState(
                      () => _showHowCalculated = !_showHowCalculated,
                    ),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      foregroundColor: JournalColors.blue700,
                    ),
                    child: const Text('Gimana dampak dihitung?'),
                  ),
                ),
                if (_showHowCalculated) ...[
                  const SizedBox(height: 4),
                  const JournalAlertBanner(
                    message:
                        'Dampak dihitung otomatis setiap catatan berstatus Berhasil. '
                        'Berat limbah dan harga ganti baru diambil dari rata-rata '
                        'kategori perangkatnya, lalu biaya perbaikanmu dikurangkan '
                        'dari harga ganti baru untuk mendapat biaya yang dihemat.',
                  ),
                ],
                if (summary.totalLogs > 0) ...[
                  const SizedBox(height: 8),
                  JournalStatusTabs(
                    activeStatus: _activeStatus,
                    summary: summary,
                    onSelect: (status) => _loadLogs(status: status, page: 1),
                  ),
                ],
                const SizedBox(height: 16),
                if (_loadingLogs)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (summary.totalLogs == 0)
                  JournalEmptyState(onAdd: _openCreate)
                else if (logs == null || logs.results.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text(
                        'Belum ada catatan dengan status ini.',
                        style: TextStyle(color: JournalColors.muted),
                      ),
                    ),
                  )
                else ...[
                  for (var i = 0; i < logs.results.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    JournalLogCard(
                      log: logs.results[i],
                      onTap: () => _openDetail(logs.results[i]),
                      onChangeStatus: (s) => _changeStatus(logs.results[i], s),
                      onEdit: () => _openEdit(logs.results[i]),
                      onDelete: () => _deleteLog(logs.results[i]),
                    ),
                  ],
                  if (totalPages > 1) ...[
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        OutlinedButton(
                          onPressed: logs.hasPrevious
                              ? () => _loadLogs(page: _page - 1)
                              : null,
                          child: const Text('Sebelumnya'),
                        ),
                        Text(
                          'Halaman $_page dari $totalPages',
                          style: const TextStyle(
                            fontSize: 13,
                            color: JournalColors.muted,
                          ),
                        ),
                        OutlinedButton(
                          onPressed: logs.hasNext
                              ? () => _loadLogs(page: _page + 1)
                              : null,
                          child: const Text('Berikutnya'),
                        ),
                      ],
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _defaultSubtitle = 'Catatan perbaikan dan dampaknya.';

  /// Halaman masuk atau daftar bersama. Setelah berhasil, [AuthState] memicu
  /// muat ulang lewat [_onAuthChanged].
  Future<void> _openAuth({required bool register}) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => register ? const RegisterPage() : const SignInPage(),
      ),
    );
  }

  /// Judul halaman ikut template Figma, tombol muat ulang di sebelahnya.
  Widget _header(String subtitle) {
    return PageHeader(
      title: 'Jurnal Perbaikan',
      subtitle: subtitle,
      trailing: IconButton(
        tooltip: 'Muat ulang',
        onPressed: _loadAll,
        icon: const Icon(Icons.refresh),
      ),
    );
  }
}
