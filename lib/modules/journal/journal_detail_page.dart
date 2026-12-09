import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/modules/journal/journal_form_page.dart';
import 'package:sparein_mobile/modules/journal/journal_formatting.dart';
import 'package:sparein_mobile/modules/journal/journal_models.dart';
import 'package:sparein_mobile/modules/journal/journal_service.dart';
import 'package:sparein_mobile/modules/journal/journal_theme.dart';
import 'package:sparein_mobile/modules/journal/journal_widgets.dart';

class JournalDetailPage extends StatefulWidget {
  const JournalDetailPage({
    super.key,
    required this.initialLog,
    required this.service,
  });

  final RepairLogItem initialLog;
  final JournalService service;

  @override
  State<JournalDetailPage> createState() => _JournalDetailPageState();
}

class _JournalDetailPageState extends State<JournalDetailPage> {
  late RepairLogItem _log;
  bool _updatingStatus = false;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _log = widget.initialLog;
    _refreshDetail();
  }

  Future<void> _refreshDetail() async {
    try {
      final fresh = await widget.service.fetchLogDetail(_log.id);
      if (mounted) {
        setState(() => _log = fresh);
      }
    } catch (_) {
      // Tetap tampilkan data awal jika refresh detail gagal.
    }
  }

  Future<void> _openEdit() async {
    final updated = await Navigator.of(context).push<RepairLogItem>(
      MaterialPageRoute(
        builder: (_) =>
            JournalFormPage(service: widget.service, existing: _log),
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _log = updated;
        _changed = true;
      });
      final impact = updated.impact;
      final text = impact == null
          ? 'Catatan tersimpan.'
          : 'Catatan tersimpan. Kamu baru saja menyelamatkan '
                '${formatKg(impact.wasteAvoidedKg)} limbah!';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDeleteJournalDialog(context, _log);
    if (!confirmed || !mounted) {
      return;
    }
    try {
      await widget.service.deleteLog(_log.id);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on JournalApiException catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _markSucceeded() async {
    setState(() => _updatingStatus = true);
    try {
      final res = await widget.service.updateStatus(
        _log.id,
        RepairStatus.succeeded,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _log = res.log;
        _updatingStatus = false;
        _changed = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status diubah jadi ${res.log.status.label}.')),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _updatingStatus = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status gagal diubah. Coba lagi.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_changed);
        }
      },
      child: Scaffold(
        backgroundColor: JournalColors.surface,
        appBar: AppBar(title: const Text('Detail catatan')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              _log.title,
              style: const TextStyle(
                fontSize: 24,
                height: 30 / 24,
                fontWeight: FontWeight.w700,
                color: JournalColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: JournalStatusBadge(status: _log.status),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _openEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Ubah'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _delete,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: JournalColors.danger,
                      side: const BorderSide(color: JournalColors.danger),
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Hapus'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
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
                  _DetailPair(
                    label: 'Tanggal perbaikan',
                    value: _log.repairedAt == null
                        ? '-'
                        : formatShortDate(_log.repairedAt),
                  ),
                  const SizedBox(height: 12),
                  _DetailPair(
                    label: 'Biaya yang dikeluarkan',
                    value: formatRupiah(_log.costSpent),
                  ),
                  const SizedBox(height: 12),
                  _DetailPair(
                    label: 'Perangkat',
                    value:
                        (_log.deviceName != null && _log.deviceName!.isNotEmpty)
                        ? _log.deviceName!
                        : 'Tidak diisi',
                  ),
                  const SizedBox(height: 12),
                  _DetailPair(
                    label: 'Panduan yang dipakai',
                    value:
                        (_log.guideTitle != null && _log.guideTitle!.isNotEmpty)
                        ? _log.guideTitle!
                        : 'Tanpa panduan',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Catatan',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: JournalColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: JournalColors.white,
                border: Border.all(color: JournalColors.blue200),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                _log.notes.isNotEmpty ? _log.notes : 'Tidak ada catatan.',
                style: TextStyle(
                  fontSize: 15,
                  height: 22 / 15,
                  color: _log.notes.isNotEmpty
                      ? JournalColors.ink
                      : JournalColors.muted,
                ),
              ),
            ),
            const SizedBox(height: 16),
            _buildImpactSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildImpactSection() {
    if (_log.status == RepairStatus.succeeded && _log.impact != null) {
      final impact = _log.impact!;
      final basisText = _log.impactBasis != null
          ? 'Dihitung dari rata-rata berat dan harga baru kategori '
                '${_log.impactBasis}, lalu dikurangi biaya perbaikanmu.'
          : 'Dihitung dari perkiraan standar karena kategori perangkat ini '
                'belum punya data rata-rata.';
      final computedText = _log.impactComputedAt != null
          ? ' Dihitung pada ${formatShortDate(_log.impactComputedAt)}.'
          : '';

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: JournalColors.successPanelBg,
          border: Border.all(color: JournalColors.successText),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Dampak perbaikan ini',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: JournalColors.ink,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MiniImpactCard(
                    icon: Icons.eco_outlined,
                    iconColor: JournalColors.success,
                    iconBg: JournalColors.successBg,
                    value: formatKg(impact.wasteAvoidedKg),
                    label: 'limbah elektronik terhindar',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MiniImpactCard(
                    icon: Icons.account_balance_wallet_outlined,
                    iconColor: JournalColors.blue500,
                    iconBg: JournalColors.blue100,
                    value: formatRupiahShort(impact.costAvoided),
                    label: 'biaya ganti baru terhindar',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '$basisText$computedText',
              style: const TextStyle(
                fontSize: 13,
                height: 19 / 13,
                color: JournalColors.muted,
              ),
            ),
          ],
        ),
      );
    }

    if (_log.status == RepairStatus.succeeded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const JournalAlertBanner(
            message:
                'Dampak belum bisa dihitung karena perangkatnya tidak diisi.',
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: _openEdit,
            child: const Text('Lengkapi catatan'),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const JournalAlertBanner(
          message:
              'Dampak dihitung otomatis kalau status catatan ini Berhasil.',
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: _updatingStatus ? null : _markSucceeded,
          child: Text(_updatingStatus ? 'Menyimpan…' : 'Tandai berhasil'),
        ),
      ],
    );
  }
}

class _DetailPair extends StatelessWidget {
  const _DetailPair({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: JournalColors.muted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: JournalColors.ink,
          ),
        ),
      ],
    );
  }
}

class _MiniImpactCard extends StatelessWidget {
  const _MiniImpactCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: JournalColors.white,
        border: Border.all(color: JournalColors.blue200),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: JournalColors.muted),
          ),
        ],
      ),
    );
  }
}
