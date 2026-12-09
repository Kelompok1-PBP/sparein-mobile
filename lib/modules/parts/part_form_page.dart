import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/modules/parts/models/part.dart';
import 'package:sparein_mobile/modules/parts/models/part_draft.dart';
import 'package:sparein_mobile/modules/parts/parts_login_page.dart';
import 'package:sparein_mobile/modules/parts/parts_service.dart';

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
/// Kembali `true` lewat `Navigator.pop` kalau tersimpan.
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

  /// Dinaikkan saat reset supaya semua kolom dibuat ulang dalam keadaan kosong.
  int _resetCount = 0;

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
            builder: (_) => PartsLoginPage(service: widget.service),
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

  void _reset() {
    for (final controller in _controllers) {
      controller.clear();
    }
    setState(() {
      _category = null;
      _device = null;
      _serverErrors = const {};
      _resetCount++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sourceError = _serverErrors['source'];
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah suku cadang')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          key: ValueKey(_resetCount),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SectionTitle('Data suku cadang'),
              TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                decoration: _input(
                  'Nama suku cadang',
                  hint: 'Contoh Baterai iPhone 11',
                ),
                validator: _check(
                  'name',
                  (v) => _required(v, 'Nama wajib diisi.', 200),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _partNumber,
                textInputAction: TextInputAction.next,
                decoration: _input(
                  'Nomor part (opsional)',
                  hint: 'Kode resmi dari pabrik kalau ada',
                ),
                validator: _check('part_number', (v) => _maxLength(v, 100)),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: _input('Kategori'),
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
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                minLines: 2,
                maxLines: 5,
                keyboardType: TextInputType.multiline,
                decoration: _input('Deskripsi (opsional)'),
                validator: _check('description', (_) => null),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _imageUrl,
                keyboardType: TextInputType.url,
                decoration: _input('URL gambar (opsional)', hint: 'https://…'),
                validator: _check(
                  'image_url',
                  (v) => v.isEmpty
                      ? null
                      : _httpsError(v, 'URL gambar harus diawali https://.'),
                ),
              ),
              const _SectionTitle('Cocok untuk perangkat'),
              _deviceField(),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                decoration: _input(
                  'Catatan (opsional)',
                  hint: 'Contoh Cuma versi global',
                ),
                validator: _check('note', (v) => _maxLength(v, 200)),
              ),
              const _SectionTitle('Tempat beli (opsional)'),
              Text(
                'Kalau salah satu kolom toko diisi, nama toko, kota, harga, '
                'dan link toko wajib diisi.',
                style: theme.textTheme.bodySmall,
              ),
              if (sourceError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    sourceError,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _vendor,
                textInputAction: TextInputAction.next,
                decoration: _input('Nama toko'),
                validator: _check(
                  'vendor_name',
                  (v) => _sourceRequired(v, 'Nama toko wajib diisi.', 100),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _city,
                textInputAction: TextInputAction.next,
                decoration: _input('Kota'),
                validator: _check(
                  'city',
                  (v) => _sourceRequired(v, 'Kota wajib diisi.', 100),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _price,
                textInputAction: TextInputAction.next,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _input('Harga (Rp)', hint: '185000'),
                validator: _check('price', _priceError),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _url,
                textInputAction: TextInputAction.next,
                keyboardType: TextInputType.url,
                decoration: _input('Link toko', hint: 'https://…'),
                validator: _check('url', _urlError),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _contact,
                decoration: _input(
                  'Kontak (opsional)',
                  hint: 'Nomor WhatsApp atau akun toko',
                ),
                validator: _check('contact', (v) => _maxLength(v, 100)),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : _reset,
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: _saving
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Simpan'),
                ),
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
          initialValue: _device,
          isExpanded: true,
          decoration: _input('Perangkat'),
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

InputDecoration _input(String label, {String? hint}) => InputDecoration(
  labelText: label,
  hintText: hint,
  border: const OutlineInputBorder(),
);

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
