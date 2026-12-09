import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/modules/guides/guide_session.dart';
import 'package:sparein_mobile/modules/guides/guide_widgets.dart';
import 'package:sparein_mobile/modules/guides/repair_guide.dart';

class GuideEditorPage extends StatefulWidget {
  const GuideEditorPage({super.key, required this.session});

  final GuideSession session;

  @override
  State<GuideEditorPage> createState() => _GuideEditorPageState();
}

class _GuideEditorPageState extends State<GuideEditorPage> {
  final _form = GlobalKey<FormState>();
  final _warnings = <_WarningInput>[];
  final _steps = <_StepInput>[_StepInput()];
  late Future<List<GuideDevice>> _devices = widget.session.loadEditorDevices();
  String _title = '', _summary = '', _minutes = '', _tools = '';
  int? _device;
  GuideDifficulty? _difficulty;
  String? _error;
  bool _published = false, _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    if (!_form.currentState!.validate()) {
      setState(() => _error = 'Periksa kolom yang ditandai sebelum menyimpan.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    FocusScope.of(context).unfocus();
    final fields = {
      'title': _title.trim(),
      'device': '$_device',
      'summary': _summary.trim(),
      'difficulty': _difficulty!.apiValue,
      'time_required_minutes': _minutes.trim(),
      'tools': _tools.trim(),
      if (_published) 'published': 'on',
      'steps-TOTAL_FORMS': '${_steps.length}',
      'steps-INITIAL_FORMS': '0',
      'warnings-TOTAL_FORMS': '${_warnings.length}',
      'warnings-INITIAL_FORMS': '0',
      for (final (i, step) in _steps.indexed) ...{
        'steps-$i-order': '${i + 1}',
        'steps-$i-title': step.title.trim(),
        'steps-$i-detail': step.detail.trim(),
        'steps-$i-image_url': step.imageUrl.trim(),
      },
      for (final (i, warning) in _warnings.indexed) ...{
        'warnings-$i-level': warning.level,
        'warnings-$i-message': warning.message.trim(),
      },
    };
    try {
      final id = await widget.session.createGuide(fields);
      if (mounted) Navigator.pop(context, id);
    } on GuideRequestError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Simpanan belum dapat dikonfirmasi. Periksa katalog sebelum mencoba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _moveStep(int from, int to) {
    setState(() => _steps.insert(to, _steps.removeAt(from)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = guideTheme(context);
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Tulis panduan')),
        body: FutureBuilder<List<GuideDevice>>(
          future: _devices,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              final error = snapshot.error;
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        error is GuideRequestError
                            ? error.message
                            : 'Perangkat gagal dimuat.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () {
                          final request = widget.session.loadEditorDevices();
                          setState(() {
                            _devices = request;
                          });
                        },
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return _buildForm(context, snapshot.requireData);
          },
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context, List<GuideDevice> devices) {
    final colors = Theme.of(context).colorScheme;
    return Form(
      key: _form,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GuideSection(
                  title: '1. Info dasar',
                  children: [
                    _field(
                      'Judul panduan',
                      (v) => _title = v,
                      limit: 150,
                      hint: 'Contoh: Ganti baterai iPhone 11',
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: _device,
                      decoration: const InputDecoration(labelText: 'Perangkat'),
                      items: devices
                          .map(
                            (device) => DropdownMenuItem(
                              value: device.id,
                              child: Text(
                                device.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      validator: (value) =>
                          value == null ? 'Pilih perangkat.' : null,
                      onChanged: _saving ? null : (value) => _device = value,
                    ),
                    const SizedBox(height: 12),
                    _field(
                      'Ringkasan',
                      (v) => _summary = v,
                      lines: 3,
                      limit: 500,
                      hint: 'Ceritakan singkat apa yang dikerjakan.',
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<GuideDifficulty>(
                      isExpanded: true,
                      initialValue: _difficulty,
                      decoration: const InputDecoration(
                        labelText: 'Tingkat kesulitan',
                      ),
                      items: GuideDifficulty.values
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(value.label),
                            ),
                          )
                          .toList(),
                      validator: (value) =>
                          value == null ? 'Pilih tingkat kesulitan.' : null,
                      onChanged: _saving
                          ? null
                          : (value) => _difficulty = value,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      enabled: !_saving,
                      decoration: const InputDecoration(
                        labelText: 'Perkiraan waktu',
                        suffixText: 'menit',
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      onChanged: (value) => _minutes = value,
                      validator: (value) => (int.tryParse(value ?? '') ?? 0) < 1
                          ? 'Masukkan waktu minimal 1 menit.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    _field(
                      'Alat yang dibutuhkan (opsional)',
                      (v) => _tools = v,
                      lines: 3,
                      optional: true,
                      hint: 'Satu alat per baris.',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                GuideSection(
                  title: '2. Peringatan keselamatan',
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.tertiaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                          'Tambahkan peringatan untuk langkah yang berisiko, misalnya saat bekerja dengan listrik, panas, baterai, atau benda tajam.',
                        ),
                      ),
                    ),
                    for (final (index, warning) in _warnings.indexed)
                      Padding(
                        key: ObjectKey(warning),
                        padding: const EdgeInsets.only(top: 10),
                        child: GuideSection(
                          title: 'Peringatan ${index + 1}',
                          children: [
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: warning.level,
                              decoration: const InputDecoration(
                                labelText: 'Tingkat peringatan',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'info',
                                  child: Text('Info'),
                                ),
                                DropdownMenuItem(
                                  value: 'caution',
                                  child: Text('Hati-hati'),
                                ),
                                DropdownMenuItem(
                                  value: 'danger',
                                  child: Text('Bahaya'),
                                ),
                              ],
                              onChanged: _saving
                                  ? null
                                  : (value) => warning.level = value!,
                            ),
                            const SizedBox(height: 12),
                            _field(
                              'Pesan',
                              (v) => warning.message = v,
                              initial: warning.message,
                              lines: 2,
                              limit: 300,
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: _saving
                                    ? null
                                    : () => setState(
                                        () => _warnings.removeAt(index),
                                      ),
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Hapus peringatan'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _saving || _warnings.length >= 50
                          ? null
                          : () =>
                                setState(() => _warnings.add(_WarningInput())),
                      icon: const Icon(Icons.add),
                      label: const Text('Tambah peringatan'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                GuideSection(
                  title: '3. Langkah-langkah',
                  children: [
                    for (final (index, step) in _steps.indexed)
                      Padding(
                        key: ObjectKey(step),
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GuideSection(
                          title: 'Langkah ${index + 1}',
                          children: [
                            _field(
                              'Judul langkah',
                              (v) => step.title = v,
                              initial: step.title,
                              limit: 120,
                            ),
                            const SizedBox(height: 12),
                            _field(
                              'Penjelasan',
                              (v) => step.detail = v,
                              initial: step.detail,
                              lines: 3,
                            ),
                            const SizedBox(height: 12),
                            _field(
                              'URL gambar (opsional)',
                              (v) => step.imageUrl = v,
                              initial: step.imageUrl,
                              optional: true,
                              limit: 200,
                              url: true,
                            ),
                            Wrap(
                              alignment: WrapAlignment.end,
                              children: [
                                IconButton(
                                  tooltip: 'Pindahkan langkah ke atas',
                                  onPressed: _saving || index == 0
                                      ? null
                                      : () => _moveStep(index, index - 1),
                                  icon: const Icon(Icons.keyboard_arrow_up),
                                ),
                                IconButton(
                                  tooltip: 'Pindahkan langkah ke bawah',
                                  onPressed:
                                      _saving || index == _steps.length - 1
                                      ? null
                                      : () => _moveStep(index, index + 1),
                                  icon: const Icon(Icons.keyboard_arrow_down),
                                ),
                                IconButton(
                                  tooltip: 'Hapus langkah',
                                  onPressed: _saving || _steps.length == 1
                                      ? null
                                      : () => setState(
                                          () => _steps.removeAt(index),
                                        ),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: _saving || _steps.length >= 100
                          ? null
                          : () => setState(() => _steps.add(_StepInput())),
                      icon: const Icon(Icons.add),
                      label: const Text('Tambah langkah'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _published,
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _published = value!),
                  title: const Text('Terbitkan sekarang'),
                  subtitle: const Text('Kosongkan untuk menyimpan draf.'),
                ),
                if (_error != null)
                  Text(_error!, style: TextStyle(color: colors.error)),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Menyimpan…' : 'Simpan panduan'),
                ),
                TextButton(
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    String label,
    ValueChanged<String> update, {
    String? initial,
    String? hint,
    int lines = 1,
    int? limit,
    bool optional = false,
    bool url = false,
  }) {
    return TextFormField(
      enabled: !_saving,
      initialValue: initial,
      maxLines: lines,
      inputFormatters: [
        if (limit != null) LengthLimitingTextInputFormatter(limit),
      ],
      keyboardType: url ? TextInputType.url : null,
      decoration: InputDecoration(labelText: label, hintText: hint),
      onChanged: update,
      validator: (input) {
        final value = input?.trim() ?? '';
        if (value.isEmpty) return optional ? null : 'Isi kolom ini.';
        if (url) {
          final uri = Uri.tryParse(value);
          if (uri == null ||
              !uri.hasAuthority ||
              !{'http', 'https'}.contains(uri.scheme)) {
            return 'Gunakan URL gambar yang valid.';
          }
        }
        return null;
      },
    );
  }
}

class _WarningInput {
  String level = 'info';
  String message = '';
}

class _StepInput {
  String title = '', detail = '', imageUrl = '';
}
