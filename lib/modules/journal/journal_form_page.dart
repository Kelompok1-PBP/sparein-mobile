import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:sparein_mobile/modules/journal/journal_formatting.dart';
import 'package:sparein_mobile/modules/journal/journal_models.dart';
import 'package:sparein_mobile/modules/journal/journal_service.dart';
import 'package:sparein_mobile/modules/journal/journal_theme.dart';
import 'package:sparein_mobile/modules/journal/journal_widgets.dart';

class JournalFormPage extends StatefulWidget {
  const JournalFormPage({
    super.key,
    required this.service,
    this.existing,
    this.initialGuideSlug,
  });

  final JournalService service;
  final RepairLogItem? existing;
  final String? initialGuideSlug;

  @override
  State<JournalFormPage> createState() => _JournalFormPageState();
}

class _JournalFormPageState extends State<JournalFormPage> {
  static const int _titleMax = 120;
  static const int _notesMax = 2000;

  late final TextEditingController _titleController;
  late final TextEditingController _costController;
  late final TextEditingController _notesController;

  late RepairStatus _status;
  late DateTime _repairedAt;
  String? _selectedDeviceSlug;
  String? _selectedDeviceName;
  String? _selectedGuideSlug;
  String? _selectedGuideTitle;
  String? _fromGuideTitle;

  List<DeviceOption> _devices = const [];
  List<GuideOption> _guides = const [];
  bool _loadingOptions = true;
  bool _submitting = false;
  Map<String, String> _errors = {};

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final log = widget.existing;
    _titleController = TextEditingController(text: log?.title ?? '');
    _costController = TextEditingController(
      text: log != null ? '${log.costSpent}' : '0',
    );
    _notesController = TextEditingController(text: log?.notes ?? '');
    _status = log?.status ?? RepairStatus.planned;
    _repairedAt = log?.repairedAt ?? DateTime.now();
    _selectedDeviceSlug = log?.device;
    _selectedDeviceName = log?.deviceName;
    _selectedGuideSlug = log?.guide;
    _selectedGuideTitle = log?.guideTitle;
    _loadOptions();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _costController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    try {
      final options = await widget.service.fetchOptions(
        guideSlug: _editing ? null : widget.initialGuideSlug,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _devices = options.devices;
        _guides = options.guides;
        _loadingOptions = false;
        final prefill = options.prefill;
        if (!_editing && prefill != null) {
          _fromGuideTitle = prefill.guideTitle;
          _selectedGuideSlug = prefill.guide;
          _selectedGuideTitle = prefill.guideTitle;
          _selectedDeviceSlug = prefill.device;
          _selectedDeviceName = prefill.deviceName;
          _titleController.text = prefill.title;
          _status = prefill.status;
        }
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _loadingOptions = false);
    }
  }

  Map<String, String> _validateClient() {
    final errors = <String, String>{};
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      errors['title'] = 'Judul wajib diisi.';
    } else if (title.length > _titleMax) {
      errors['title'] = 'Judul maksimal 120 karakter.';
    }

    final costRaw = _costController.text.trim();
    if (costRaw.isEmpty) {
      errors['cost_spent'] = 'Isi biaya, atau 0 kalau gratis.';
    } else {
      final parsed = int.tryParse(costRaw);
      if (parsed == null) {
        errors['cost_spent'] = 'Biaya harus berupa angka.';
      } else if (parsed < 0) {
        errors['cost_spent'] = 'Biaya tidak bisa minus.';
      }
    }

    if (_notesController.text.length > _notesMax) {
      errors['notes'] = 'Catatan maksimal 2000 karakter.';
    }

    if (_selectedDeviceSlug == null && _selectedGuideSlug == null) {
      errors['device'] =
          'Isi panduan atau perangkat biar dampaknya bisa dihitung.';
    } else if (_selectedDeviceSlug != null && _selectedGuideSlug != null) {
      final match = _guides
          .where((g) => g.slug == _selectedGuideSlug)
          .firstOrNull;
      if (match != null &&
          match.device != null &&
          match.device != _selectedDeviceSlug) {
        errors['guide'] = 'Panduan ini untuk perangkat yang berbeda.';
      }
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final chosenDay = DateTime(
      _repairedAt.year,
      _repairedAt.month,
      _repairedAt.day,
    );
    if (_status == RepairStatus.succeeded && chosenDay.isAfter(today)) {
      errors['repaired_at'] =
          'Tanggal perbaikan yang berhasil tidak bisa di masa depan.';
    }

    return errors;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _repairedAt,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        _repairedAt = picked;
        _errors.remove('repaired_at');
      });
    }
  }

  Future<void> _pickGuide() async {
    final chosen = await _showSearchPicker<GuideOption>(
      title: 'Cari panduan',
      emptyClearLabel: 'Tanpa panduan',
      items: _guides,
      labelOf: (g) => g.title,
      subtitleOf: (g) => g.deviceName,
      selectedCheck: (g) => g.slug == _selectedGuideSlug,
    );
    if (!mounted || chosen == _PickerAction.cancelled) {
      return;
    }
    setState(() {
      _errors.remove('guide');
      _errors.remove('device');
      if (chosen == _PickerAction.cleared) {
        _selectedGuideSlug = null;
        _selectedGuideTitle = null;
      } else if (chosen is GuideOption) {
        _selectedGuideSlug = chosen.slug;
        _selectedGuideTitle = chosen.title;
        if (chosen.device != null && chosen.device!.isNotEmpty) {
          _selectedDeviceSlug = chosen.device;
          _selectedDeviceName = chosen.deviceName ?? chosen.device;
        }
      }
    });
  }

  Future<void> _pickDevice() async {
    final chosen = await _showSearchPicker<DeviceOption>(
      title: 'Cari perangkat',
      emptyClearLabel: 'Pilih perangkat (kosongkan)',
      items: _devices,
      labelOf: (d) => d.name,
      subtitleOf: (_) => null,
      selectedCheck: (d) => d.slug == _selectedDeviceSlug,
    );
    if (!mounted || chosen == _PickerAction.cancelled) {
      return;
    }
    setState(() {
      _errors.remove('device');
      _errors.remove('guide');
      if (chosen == _PickerAction.cleared) {
        _selectedDeviceSlug = null;
        _selectedDeviceName = null;
      } else if (chosen is DeviceOption) {
        _selectedDeviceSlug = chosen.slug;
        _selectedDeviceName = chosen.name;
      }
    });
  }

  Future<Object?> _showSearchPicker<T>({
    required String title,
    required String emptyClearLabel,
    required List<T> items,
    required String Function(T) labelOf,
    required String? Function(T) subtitleOf,
    required bool Function(T) selectedCheck,
  }) {
    return showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        var query = '';
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final filtered = items.where((item) {
              if (query.trim().isEmpty) {
                return true;
              }
              return labelOf(item)
                  .toLowerCase()
                  .contains(query.trim().toLowerCase());
            }).toList();

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.7,
              minChildSize: 0.45,
              maxChildSize: 0.9,
              builder: (_, scrollController) => Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: TextField(
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: title,
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onChanged: (value) => setSheetState(() => query = value),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.clear),
                    title: Text(emptyClearLabel),
                    onTap: () => Navigator.of(ctx).pop(_PickerAction.cleared),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(
                            child: Text(
                              'Tidak ada pilihan yang cocok.',
                              style: TextStyle(color: JournalColors.muted),
                            ),
                          )
                        : ListView.builder(
                            controller: scrollController,
                            itemCount: filtered.length,
                            itemBuilder: (_, i) {
                              final item = filtered[i];
                              final sub = subtitleOf(item);
                              return ListTile(
                                title: Text(labelOf(item)),
                                subtitle: sub == null ? null : Text(sub),
                                trailing: selectedCheck(item)
                                    ? const Icon(
                                        Icons.check,
                                        color: JournalColors.blue500,
                                      )
                                    : null,
                                onTap: () => Navigator.of(ctx).pop(item),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).then((result) => result ?? _PickerAction.cancelled);
  }

  Future<void> _submit() async {
    final clientErrors = _validateClient();
    if (clientErrors.isNotEmpty) {
      setState(() => _errors = clientErrors);
      return;
    }

    setState(() {
      _errors = {};
      _submitting = true;
    });

    final input = RepairLogInput(
      title: _titleController.text.trim(),
      status: _status,
      guide: _selectedGuideSlug,
      device: _selectedDeviceSlug,
      repairedAt: _repairedAt,
      costSpent: int.parse(_costController.text.trim()),
      notes: _notesController.text,
    );

    try {
      final saved = _editing
          ? await widget.service.updateLog(widget.existing!.id, input)
          : await widget.service.createLog(input);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(saved);
    } on JournalApiException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _submitting = false;
        _errors = e.fieldErrors.isNotEmpty
            ? e.fieldErrors
            : {'non_field_errors': e.message};
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _submitting = false;
        _errors = {'non_field_errors': 'Gagal menyimpan catatan. Coba lagi.'};
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: JournalColors.surface,
      appBar: AppBar(
        title: Text(_editing ? 'Ubah catatan' : 'Catat perbaikan'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_fromGuideTitle != null) ...[
            JournalAlertBanner(message: 'Dari panduan: $_fromGuideTitle'),
            const SizedBox(height: 12),
          ],
          if (_errors.isNotEmpty) ...[
            JournalAlertBanner(
              isError: true,
              message: _errors.containsKey('non_field_errors')
                  ? _errors['non_field_errors']!
                  : 'Ada ${_errors.length} isian yang perlu dibenerin.',
            ),
            const SizedBox(height: 12),
          ],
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
                _FieldLabel(label: 'Judul', requiredField: true),
                const SizedBox(height: 6),
                TextField(
                  controller: _titleController,
                  maxLength: _titleMax,
                  decoration: _inputDecoration(
                    hint: 'Contoh: Mengganti LCD HP Marsya yang rusak.',
                    error: _errors['title'],
                  ),
                  onChanged: (_) => setState(() => _errors.remove('title')),
                ),
                const SizedBox(height: 16),
                const _FieldLabel(label: 'Status', requiredField: true),
                const SizedBox(height: 8),
                _StatusCardsGrid(
                  selected: _status,
                  onChanged: (value) => setState(() {
                    _status = value;
                    _errors.remove('status');
                    _errors.remove('repaired_at');
                  }),
                ),
                if (_status == RepairStatus.succeeded) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'Dampak perbaikan ini akan dihitung setelah kamu simpan.',
                    style: TextStyle(
                      fontSize: 13,
                      color: JournalColors.successText,
                    ),
                  ),
                ],
                if (_errors['status'] != null) _FieldError(_errors['status']!),
                const SizedBox(height: 16),
                const _FieldLabel(
                  label: 'Panduan yang dipakai',
                  requiredField: false,
                ),
                const SizedBox(height: 6),
                _PickerTile(
                  text: _selectedGuideTitle ?? 'Tanpa panduan',
                  isPlaceholder: _selectedGuideSlug == null,
                  loading: _loadingOptions,
                  onTap: _pickGuide,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Kosongkan kalau tidak pakai panduan Sparein.',
                  style: TextStyle(fontSize: 13, color: JournalColors.muted),
                ),
                if (_errors['guide'] != null) _FieldError(_errors['guide']!),
                const SizedBox(height: 16),
                const _FieldLabel(label: 'Perangkat', requiredField: false),
                const SizedBox(height: 6),
                _PickerTile(
                  text: _selectedDeviceName ?? 'Pilih perangkat',
                  isPlaceholder: _selectedDeviceSlug == null,
                  loading: _loadingOptions,
                  onTap: _pickDevice,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Terisi otomatis dari panduan.',
                  style: TextStyle(fontSize: 13, color: JournalColors.muted),
                ),
                if (_errors['device'] != null) _FieldError(_errors['device']!),
                const SizedBox(height: 16),
                const _FieldLabel(
                  label: 'Tanggal perbaikan',
                  requiredField: true,
                ),
                const SizedBox(height: 6),
                _PickerTile(
                  text: formatShortDate(_repairedAt),
                  isPlaceholder: false,
                  icon: Icons.calendar_today_outlined,
                  onTap: _pickDate,
                ),
                if (_errors['repaired_at'] != null)
                  _FieldError(_errors['repaired_at']!),
                const SizedBox(height: 16),
                const _FieldLabel(
                  label: 'Biaya yang dikeluarkan',
                  requiredField: true,
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _costController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: _inputDecoration(
                    prefixText: 'Rp ',
                    helper:
                        'Total beli suku cadang dan alat. Isi 0 kalau gratis.',
                    error: _errors['cost_spent'],
                  ),
                  onChanged: (_) =>
                      setState(() => _errors.remove('cost_spent')),
                ),
                const SizedBox(height: 16),
                const _FieldLabel(label: 'Catatan', requiredField: false),
                const SizedBox(height: 6),
                TextField(
                  controller: _notesController,
                  maxLines: 4,
                  maxLength: _notesMax,
                  decoration: _inputDecoration(
                    hint: 'Apa yang berhasil, apa yang susah, tips buat diri sendiri nanti.',
                    error: _errors['notes'],
                  ),
                  onChanged: (_) => setState(() => _errors.remove('notes')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _submitting
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _submitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: JournalColors.blue500,
                  ),
                  child: Text(_submitting ? 'Menyimpan…' : 'Simpan catatan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    String? hint,
    String? helper,
    String? prefixText,
    String? error,
  }) {
    return InputDecoration(
      hintText: hint,
      helperText: helper,
      prefixText: prefixText,
      errorText: error,
      filled: true,
      fillColor: JournalColors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: JournalColors.blue200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: JournalColors.blue200),
      ),
    );
  }
}

enum _PickerAction { cleared, cancelled }

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, required this.requiredField});

  final String label;
  final bool requiredField;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: JournalColors.ink,
        ),
        children: [
          if (requiredField)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: JournalColors.danger),
            )
          else
            const TextSpan(
              text: ' (opsional)',
              style: TextStyle(
                fontWeight: FontWeight.w400,
                color: JournalColors.muted,
              ),
            ),
        ],
      ),
    );
  }
}

class _FieldError extends StatelessWidget {
  const _FieldError(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline,
            size: 16,
            color: JournalColors.danger,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 13, color: JournalColors.danger),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCardsGrid extends StatelessWidget {
  const _StatusCardsGrid({required this.selected, required this.onChanged});

  final RepairStatus selected;
  final ValueChanged<RepairStatus> onChanged;

  @override
  Widget build(BuildContext context) {
    const statuses = RepairStatus.values;
    return Column(
      children: [
        for (var i = 0; i < statuses.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            children: [
              for (var j = i; j < i + 2; j++) ...[
                if (j > i) const SizedBox(width: 8),
                Expanded(
                  child: _StatusCardOption(
                    status: statuses[j],
                    isSelected: statuses[j] == selected,
                    onTap: () => onChanged(statuses[j]),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _StatusCardOption extends StatelessWidget {
  const _StatusCardOption({
    required this.status,
    required this.isSelected,
    required this.onTap,
  });

  final RepairStatus status;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        constraints: const BoxConstraints(minHeight: 70),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? JournalColors.blue50 : JournalColors.white,
          border: Border.all(
            color: isSelected ? JournalColors.blue500 : JournalColors.blue200,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(status.icon, size: 20, color: status.textColor),
            const SizedBox(height: 4),
            Text(
              status.label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: JournalColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.text,
    required this.isPlaceholder,
    required this.onTap,
    this.loading = false,
    this.icon = Icons.expand_more,
  });

  final String text;
  final bool isPlaceholder;
  final VoidCallback onTap;
  final bool loading;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: loading ? null : onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: JournalColors.white,
          border: Border.all(color: JournalColors.blue200),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                loading ? 'Memuat pilihan…' : text,
                style: TextStyle(
                  fontSize: 15,
                  color: isPlaceholder
                      ? JournalColors.muted
                      : JournalColors.ink,
                ),
              ),
            ),
            Icon(icon, size: 20, color: JournalColors.muted),
          ],
        ),
      ),
    );
  }
}
