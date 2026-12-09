import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/sign_in_page.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';
import 'package:sparein_mobile/core/widgets/info_note.dart';
import 'package:sparein_mobile/modules/parts/models/part.dart';
import 'package:sparein_mobile/modules/parts/models/part_draft.dart';
import 'package:sparein_mobile/modules/parts/parts_service.dart';
import 'package:sparein_mobile/modules/parts/widgets/parts_widgets.dart';

/// Batas harga, sama dengan `MAX_PRICE` di Django.
const _maxPrice = 1000000000;

/// Kunci error server yang punya kolom sendiri di form ini.
const _fieldKeys = {
  'name',
  'part_number',
  'category',
  'description',
  'image_url',
  'device',
  'note',
  'source',
  'vendor_name',
  'city',
  'price',
  'url',
  'contact',
};

/// Jarak antar kolom di dalam kartu.
const _gap = SizedBox(height: 16);

/// `null` kalau [value] URL `https://` dengan host, selain itu [message].
String? _httpsError(String value, String message) {
  final uri = Uri.tryParse(value);
  final ok = value.startsWith('https://') && uri != null && uri.host.isNotEmpty;
  return ok ? null : message;
}

String? _maxLength(String value, int max) =>
    value.length > max ? 'Maksimal $max karakter.' : null;

/// Form tambah suku cadang lewat `POST /api/v1/parts/`.
///
/// Kembali `true` lewat `Navigator.pop` kalau tersimpan, `false` kalau batal.
class PartFormPage extends StatefulWidget {
  const PartFormPage({super.key, required this.service});

  final PartsService service;

  @override
  State<PartFormPage> createState() => _PartFormPageState();
}

class _PartFormPageState extends State<PartFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _partNumber = TextEditingController();
  final _description = TextEditingController();
  final _imageUrl = TextEditingController();
  final _note = TextEditingController();
  final _vendor = TextEditingController();
  final _city = TextEditingController();
  final _price = TextEditingController();
  final _url = TextEditingController();
  final _contact = TextEditingController();

  late final _controllers = [
    _name,
    _partNumber,
    _description,
    _imageUrl,
    _note,
    ..._sourceControllers,
  ];
  late final _sourceControllers = [_vendor, _city, _price, _url, _contact];

  late Future<List<DeviceOption>> _devices;
  String? _category;
  String? _device;
  Map<String, String> _serverErrors = const {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _devices = widget.service.fetchDevices();
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  bool get _hasSource =>
      _sourceControllers.any((controller) => controller.text.trim().isNotEmpty);

  void _reloadDevices() {
    setState(() {
      _devices = widget.service.fetchDevices();
    });
  }

  /// Validator kolom teks: cek lokal dulu, lalu error dari server.
  FormFieldValidator<String> _check(
    String key,
    String? Function(String value) local,
  ) {
    return (value) => local((value ?? '').trim()) ?? _serverErrors[key];
  }

  String? _required(String value, String message, int max) =>
      value.isEmpty ? message : _maxLength(value, max);

  String? _sourceRequired(String value, String message, int max) =>
      _hasSource ? _required(value, message, max) : _maxLength(value, max);

  String? _priceError(String value) {
    if (!_hasSource) return null;
    if (value.isEmpty) return 'Harga wajib diisi.';
    final price = int.tryParse(value);
    if (price == null) return 'Harga harus berupa angka.';
    if (price < 1) return 'Harga minimal Rp 1.';
    if (price > _maxPrice) return 'Harga terlalu besar.';
    return null;
  }

  String? _urlError(String value) {
    if (!_hasSource) return null;
    if (value.isEmpty) return 'Link toko wajib diisi.';
    return _httpsError(value, 'Link toko harus pakai https://.');
  }

  PartDraft _draft() {
    return PartDraft(
      name: _name.text.trim(),
      partNumber: _partNumber.text.trim(),
      category: _category!,
      description: _description.text.trim(),
      imageUrl: _imageUrl.text.trim(),
      deviceSlug: _device!,
      deviceNote: _note.text.trim(),
      source: _hasSource
          ? PartSourceDraft(
              vendorName: _vendor.text.trim(),
              city: _city.text.trim(),
              price: int.parse(_price.text.trim()),
              url: _url.text.trim(),
              contact: _contact.text.trim(),
            )
          : null,
    );
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (_saving) return;
    _serverErrors = const {};
    if (!_formKey.currentState!.validate()) return;
    if (_device == null) {
      _snack('Daftar perangkat belum termuat. Coba muat ulang dulu.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    ApiException? apiError;
    try {
      final part = await widget.service.createPart(_draft());
      if (!mounted) return;
      _snack('${part.name} tersimpan.');
      Navigator.pop(context, true);
      return;
    } on ApiException catch (error) {
      apiError = error;
    } catch (_) {
      if (mounted) _snack('Gagal menyimpan. Periksa koneksi lalu coba lagi.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    // Tombol aktif lagi dulu, baru tampilkan dialog atau halaman masuk.
    if (apiError != null && mounted) await _showApiError(apiError);
  }

  Future<void> _showApiError(ApiException error) async {
    switch (error.statusCode) {
      case 400:
        final errors = partFieldErrors(error.body);
        setState(() => _serverErrors = errors);
        _formKey.currentState!.validate();
        final other = [
          for (final entry in errors.entries)
            if (!_fieldKeys.contains(entry.key)) entry.value,
        ];
        _snack(
          other.isEmpty ? 'Periksa kolom yang ditandai.' : other.join(' '),
        );
      case 401:
        widget.service.logout();
        _snack('Sesi berakhir. Masuk lagi untuk menyimpan.');
        final signedIn = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => SignInPage(service: widget.service.authService),
          ),
        );
        if (!mounted) return;
        if (signedIn == true) _snack('Sudah masuk. Tekan Simpan lagi.');
      case 403:
        final username = widget.service.auth.username ?? 'ini';
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Butuh akun Contributor'),
            content: Text(
              'Akun $username belum bisa menambah suku cadang. Minta admin '
              'Sparein mengubah peran akunmu menjadi Contributor.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        );
      default:
        _snack('Gagal menyimpan (kode ${error.statusCode}). Coba lagi nanti.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sourceError = _serverErrors['source'];
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah suku cadang')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _FormSection(
                title: '1. Info suku cadang',
                children: [
                  const FieldLabel('Nama suku cadang', required: true),
                  TextFormField(
                    key: const ValueKey('part-name'),
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      helperText: 'Contoh: Baterai iPhone 11.',
                    ),
                    validator: _check(
                      'name',
                      (v) => _required(v, 'Nama wajib diisi.', 200),
                    ),
                  ),
                  _gap,
                  const FieldLabel('Nomor part', optional: true),
                  TextFormField(
                    key: const ValueKey('part-number'),
                    controller: _partNumber,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      helperText: 'Kode resmi dari pabrik kalau ada.',
                    ),
                    validator: _check('part_number', (v) => _maxLength(v, 100)),
                  ),
                  _gap,
                  const FieldLabel('Kategori', required: true),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    key: const ValueKey('part-category'),
                    initialValue: _category,
                    hint: const Text('Pilih kategori'),
                    items: [
                      for (final entry in partCategories.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                    ],
                    onChanged: (value) => setState(() => _category = value),
                    validator: (value) => value == null
                        ? 'Pilih kategori.'
                        : _serverErrors['category'],
                  ),
                  _gap,
                  const FieldLabel('Deskripsi', optional: true),
                  TextFormField(
                    key: const ValueKey('part-description'),
                    controller: _description,
                    minLines: 4,
                    maxLines: 8,
                    keyboardType: TextInputType.multiline,
                    decoration: const InputDecoration(
                      hintText: 'Jelaskan singkat suku cadang ini.',
                    ),
                    validator: _check('description', (_) => null),
                  ),
                  _gap,
                  const FieldLabel('URL gambar', optional: true),
                  TextFormField(
                    key: const ValueKey('part-image-url'),
                    controller: _imageUrl,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(hintText: 'https://'),
                    validator: _check(
                      'image_url',
                      (v) => v.isEmpty
                          ? null
                          : _httpsError(
                              v,
                              'URL gambar harus diawali https://.',
                            ),
                    ),
                  ),
                ],
              ),
              _FormSection(
                title: '2. Cocok untuk perangkat',
                children: [
                  _InnerBlock(
                    title: 'Perangkat 1',
                    children: [
                      const FieldLabel('Perangkat', required: true),
                      _deviceField(),
                      _gap,
                      const FieldLabel('Catatan', optional: true),
                      TextFormField(
                        key: const ValueKey('part-note'),
                        controller: _note,
                        decoration: const InputDecoration(
                          hintText: 'Semua varian',
                        ),
                        validator: _check('note', (v) => _maxLength(v, 200)),
                      ),
                    ],
                  ),
                ],
              ),
              _FormSection(
                title: '3. Tempat beli (opsional)',
                children: [
                  const InfoNote(
                    'Sebagian data toko masuk otomatis. Kalau kamu tahu toko '
                    'lain, tambahkan di sini.',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Kalau salah satu kolom toko diisi, nama toko, kota, '
                    'harga, dan link toko wajib diisi.',
                    style: text.bodyMedium?.copyWith(color: AppColors.muted),
                  ),
                  if (sourceError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        sourceError,
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  _InnerBlock(
                    title: 'Toko 1',
                    children: [
                      const FieldLabel('Nama toko', required: true),
                      TextFormField(
                        key: const ValueKey('source-vendor'),
                        controller: _vendor,
                        textInputAction: TextInputAction.next,
                        validator: _check(
                          'vendor_name',
                          (v) =>
                              _sourceRequired(v, 'Nama toko wajib diisi.', 100),
                        ),
                      ),
                      _gap,
                      const FieldLabel('Kota', required: true),
                      TextFormField(
                        key: const ValueKey('source-city'),
                        controller: _city,
                        textInputAction: TextInputAction.next,
                        validator: _check(
                          'city',
                          (v) => _sourceRequired(v, 'Kota wajib diisi.', 100),
                        ),
                      ),
                      _gap,
                      const FieldLabel('Harga', required: true),
                      TextFormField(
                        key: const ValueKey('source-price'),
                        controller: _price,
                        textInputAction: TextInputAction.next,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          prefixText: 'Rp ',
                          prefixStyle: TextStyle(color: AppColors.muted),
                          hintText: '185000',
                        ),
                        validator: _check('price', _priceError),
                      ),
                      _gap,
                      const FieldLabel('Link toko', required: true),
                      TextFormField(
                        key: const ValueKey('source-url'),
                        controller: _url,
                        textInputAction: TextInputAction.next,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          helperText: 'Harus diawali https://',
                        ),
                        validator: _check('url', _urlError),
                      ),
                      _gap,
                      const FieldLabel('Kontak', optional: true),
                      TextFormField(
                        key: const ValueKey('source-contact'),
                        controller: _contact,
                        decoration: const InputDecoration(
                          hintText: 'Nomor WhatsApp atau akun toko',
                        ),
                        validator: _check('contact', (v) => _maxLength(v, 100)),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Tetap biru saat menyimpan supaya spinner putih kelihatan;
              // ketukan diabaikan, dan _submit juga menolak saat _saving.
              AbsorbPointer(
                absorbing: _saving,
                child: FilledButton(
                  onPressed: _submit,
                  child: _saving
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : const Text('Simpan suku cadang'),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _saving ? null : () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _deviceField() {
    return FutureBuilder<List<DeviceOption>>(
      future: _devices,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: LinearProgressIndicator(),
          );
        }
        if (snapshot.hasError) {
          return Row(
            children: [
              const Expanded(child: Text('Gagal memuat daftar perangkat.')),
              TextButton(
                onPressed: _reloadDevices,
                child: const Text('Coba lagi'),
              ),
            ],
          );
        }
        final devices = snapshot.data ?? const <DeviceOption>[];
        if (devices.isEmpty) {
          return const Text(
            'Belum ada perangkat di Sparein. Tambahkan perangkat dulu '
            'lewat situs web.',
          );
        }
        return DropdownButtonFormField<String>(
          key: const ValueKey('part-device'),
          initialValue: _device,
          isExpanded: true,
          hint: const Text('Pilih perangkat'),
          items: [
            for (final device in devices)
              DropdownMenuItem(
                value: device.slug,
                child: Text(device.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (value) => setState(() => _device = value),
          validator: (value) =>
              value == null ? 'Pilih perangkat.' : _serverErrors['device'],
        );
      },
    );
  }
}

/// Judul kelompok (mis. "1. Info suku cadang") di atas kartu berisi kolom.
class _FormSection extends StatelessWidget {
  const _FormSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700, color: AppColors.ink),
          ),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Blok "Perangkat 1" / "Toko 1" di dalam kartu kelompok.
class _InnerBlock extends StatelessWidget {
  const _InnerBlock({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.blue200),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w600, color: AppColors.ink),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}
