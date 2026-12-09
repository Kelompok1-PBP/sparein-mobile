import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/modules/journal/journal_formatting.dart';
import 'package:sparein_mobile/modules/journal/journal_models.dart';
import 'package:sparein_mobile/modules/journal/journal_theme.dart';

class JournalAlertBanner extends StatelessWidget {
  const JournalAlertBanner({
    super.key,
    required this.message,
    this.isError = false,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final accent = isError ? JournalColors.danger : JournalColors.blue500;
    final bg = isError ? JournalColors.dangerBg : JournalColors.infoBg;
    final icon = isError ? Icons.error_outline : Icons.info_outline;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        border: Border(left: BorderSide(color: accent, width: 4)),
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(10),
          bottomRight: Radius.circular(10),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 14,
                height: 20 / 14,
                color: JournalColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class JournalStatusBadge extends StatelessWidget {
  const JournalStatusBadge({super.key, required this.status});

  final RepairStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: status.backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: 15, color: status.textColor),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              status.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w600,
                color: status.textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class JournalTileData {
  const JournalTileData({
    required this.keyName,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.value,
    required this.label,
  });

  final String keyName;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String value;
  final String label;
}

class JournalImpactTiles extends StatelessWidget {
  const JournalImpactTiles({super.key, required this.stats, this.totalNotes});

  final ImpactStats stats;
  final int? totalNotes;

  List<JournalTileData> _buildTiles() {
    final tiles = <JournalTileData>[
      JournalTileData(
        keyName: 'succeeded',
        icon: Icons.check_circle_outline,
        iconColor: JournalColors.success,
        iconBg: JournalColors.successBg,
        value: '${stats.repairs}',
        label: 'perbaikan berhasil',
      ),
      JournalTileData(
        keyName: 'waste',
        icon: Icons.eco_outlined,
        iconColor: JournalColors.success,
        iconBg: JournalColors.successBg,
        value: formatKg(stats.wasteAvoidedKg),
        label: 'limbah elektronik terhindar',
      ),
      JournalTileData(
        keyName: 'cost',
        icon: Icons.account_balance_wallet_outlined,
        iconColor: JournalColors.blue500,
        iconBg: JournalColors.blue100,
        value: formatRupiahShort(stats.costAvoided),
        label: 'biaya ganti baru yang dihemat',
      ),
    ];

    if (totalNotes != null) {
      tiles.add(
        JournalTileData(
          keyName: 'total',
          icon: Icons.edit_note_outlined,
          iconColor: JournalColors.muted,
          iconBg: JournalColors.mutedBg,
          value: '$totalNotes',
          label: 'total catatan',
        ),
      );
    }

    return tiles;
  }

  @override
  Widget build(BuildContext context) {
    final tiles = _buildTiles();
    final rows = <Widget>[];
    for (var i = 0; i < tiles.length; i += 2) {
      final first = tiles[i];
      final second = (i + 1 < tiles.length) ? tiles[i + 1] : null;
      if (rows.isNotEmpty) {
        rows.add(const SizedBox(height: 12));
      }
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _ImpactTileCard(tile: first)),
              if (second != null) ...[
                const SizedBox(width: 12),
                Expanded(child: _ImpactTileCard(tile: second)),
              ],
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _ImpactTileCard extends StatelessWidget {
  const _ImpactTileCard({required this.tile});

  final JournalTileData tile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: JournalColors.white,
        border: Border.all(color: JournalColors.blue200),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tile.iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(tile.icon, size: 20, color: tile.iconColor),
          ),
          const SizedBox(height: 8),
          Text(
            tile.value,
            style: const TextStyle(
              fontSize: 24,
              height: 30 / 24,
              fontWeight: FontWeight.w700,
              color: JournalColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            tile.label,
            style: const TextStyle(
              fontSize: 13,
              height: 18 / 13,
              color: JournalColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class JournalStatusTabs extends StatelessWidget {
  const JournalStatusTabs({
    super.key,
    required this.activeStatus,
    required this.summary,
    required this.onSelect,
  });

  final String activeStatus;
  final JournalSummary summary;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final tabs = <({String key, String label})>[
      (key: '', label: 'Semua'),
      for (final s in RepairStatus.values) (key: s.value, label: s.label),
    ];

    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: JournalColors.blue200)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final tab in tabs)
              InkWell(
                onTap: () => onSelect(tab.key),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: activeStatus == tab.key
                            ? JournalColors.blue500
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Text(
                    '${tab.label} (${summary.countFor(tab.key)})',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: activeStatus == tab.key
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: activeStatus == tab.key
                          ? JournalColors.blue700
                          : JournalColors.ink,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class JournalLogCard extends StatelessWidget {
  const JournalLogCard({
    super.key,
    required this.log,
    required this.onTap,
    required this.onChangeStatus,
    required this.onEdit,
    required this.onDelete,
  });

  final RepairLogItem log;
  final VoidCallback onTap;
  final ValueChanged<RepairStatus> onChangeStatus;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  Future<void> _showStatusSheet(BuildContext context) async {
    final chosen = await showModalBottomSheet<RepairStatus>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Ubah status',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            for (final s in RepairStatus.values)
              ListTile(
                leading: Icon(s.icon, color: s.textColor),
                title: Text(s.label),
                trailing: s == log.status
                    ? const Icon(Icons.check, color: JournalColors.blue500)
                    : null,
                onTap: () => Navigator.of(ctx).pop(s),
              ),
          ],
        ),
      ),
    );
    if (chosen != null && chosen != log.status) {
      onChangeStatus(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: JournalColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: JournalColors.blue200),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // badge pindah ke bawah judul kalau layarnya sempit
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          log.title,
                          style: const TextStyle(
                            fontSize: 16,
                            height: 24 / 16,
                            fontWeight: FontWeight.w600,
                            color: JournalColors.ink,
                          ),
                        ),
                        JournalStatusBadge(status: log.status),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Menu catatan',
                    icon: const Icon(
                      Icons.more_vert,
                      size: 20,
                      color: JournalColors.muted,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    onSelected: (action) {
                      if (action == 'status') {
                        _showStatusSheet(context);
                      } else if (action == 'edit') {
                        onEdit();
                      } else if (action == 'delete') {
                        onDelete();
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'status',
                        child: Text('Ubah status'),
                      ),
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Hapus',
                          style: TextStyle(color: JournalColors.danger),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                log.relatedSubtitle,
                style: const TextStyle(
                  fontSize: 14,
                  height: 20 / 14,
                  color: JournalColors.muted,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  if (log.repairedAt != null)
                    _MetaItem(
                      icon: Icons.calendar_today_outlined,
                      text: formatShortDate(log.repairedAt),
                    ),
                  _MetaItem(
                    icon: Icons.account_balance_wallet_outlined,
                    text: formatRupiah(log.costSpent),
                  ),
                  if (log.impact != null)
                    _MetaItem(
                      icon: Icons.eco_outlined,
                      text:
                          '${formatKg(log.impact!.wasteAvoidedKg)} limbah terhindar',
                      color: JournalColors.successText,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.icon,
    required this.text,
    this.color = JournalColors.muted,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(fontSize: 13, height: 18 / 13, color: color),
        ),
      ],
    );
  }
}

class JournalEmptyState extends StatelessWidget {
  const JournalEmptyState({super.key, required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: JournalColors.blue50,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.inbox_outlined,
            size: 40,
            color: JournalColors.blue500,
          ),
          const SizedBox(height: 14),
          const Text(
            'Jurnalmu masih kosong. Catat perbaikan pertamamu, sekecil apa pun.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              height: 22 / 15,
              color: JournalColors.ink,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onAdd,
            style: FilledButton.styleFrom(
              backgroundColor: JournalColors.blue500,
            ),
            child: const Text('Tambah catatan'),
          ),
        ],
      ),
    );
  }
}

Future<bool> showDeleteJournalDialog(
  BuildContext context,
  RepairLogItem log,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus catatan ini?'),
      content: Text(
        'Catatan "${log.title}" akan dihapus. '
        'Dampaknya juga ikut dikurangi dari total kamu.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: FilledButton.styleFrom(backgroundColor: JournalColors.danger),
          child: const Text('Ya, hapus'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
