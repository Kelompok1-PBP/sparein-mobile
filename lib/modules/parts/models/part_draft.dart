/// Data form tambah suku cadang untuk `POST /api/v1/parts/`.
library;

/// Pilihan perangkat dari `GET /api/v1/devices/`.
class DeviceOption {
  const DeviceOption({required this.slug, required this.name});

  factory DeviceOption.fromJson(Map<String, dynamic> json) {
    final slug = json['slug'] is String ? json['slug'] as String : '';
    final name = json['name'] is String ? json['name'] as String : '';
    return DeviceOption(slug: slug, name: name.isNotEmpty ? name : slug);
  }

  final String slug;
  final String name;
}

class PartSourceDraft {
  const PartSourceDraft({
    required this.vendorName,
    required this.city,
    required this.price,
    required this.url,
    this.contact = '',
  });

  final String vendorName;
  final String city;
  final int price;
  final String url;
  final String contact;

  Map<String, dynamic> toJson() => {
    'vendor_name': vendorName,
    'city': city,
    'price': price,
    'url': url,
    'contact': contact,
  };
}

class PartDraft {
  const PartDraft({
    required this.name,
    required this.category,
    required this.deviceSlug,
    this.partNumber = '',
    this.description = '',
    this.imageUrl = '',
    this.deviceNote = '',
    this.source,
  });

  final String name;
  final String category;
  final String deviceSlug;
  final String partNumber;
  final String description;
  final String imageUrl;
  final String deviceNote;

  /// Toko opsional, null kalau bagian toko di form dikosongkan.
  final PartSourceDraft? source;

  Map<String, dynamic> toJson() {
    final source = this.source;
    return {
      'name': name,
      'part_number': partNumber,
      'category': category,
      'description': description,
      'image_url': imageUrl,
      'compatibilities': [
        {'device': deviceSlug, 'note': deviceNote},
      ],
      'sources': [if (source != null) source.toJson()],
    };
  }
}

/// Error 400 dari DRF jadi pesan per kolom form.
///
/// Kunci hasilnya nama kolom: `name`, `part_number`, `category`,
/// `description`, `image_url`, `device`, `note`, `vendor_name`, `city`,
/// `price`, `url`, `contact`. Error daftar toko secara umum masuk `source`,
/// dan `detail`/`non_field_errors` masuk `form`. Baris bersarang boleh berupa
/// list (DRF lama) atau map berkunci indeks baris (DRF 3.18).
Map<String, String> partFieldErrors(Object? body) {
  final errors = <String, String>{};
  void put(String key, Object? value) {
    final message = _messages(value);
    if (message.isEmpty) return;
    errors.update(key, (old) => '$old $message', ifAbsent: () => message);
  }

  if (body is! Map) {
    put('form', 'Isian ditolak server.');
    return errors;
  }
  body.forEach((key, value) {
    switch (key) {
      case 'compatibilities':
        _rows(value, (field, m) => put(field == 'note' ? 'note' : 'device', m));
      case 'sources':
        _rows(value, (field, m) => put(field ?? 'source', m));
      case 'detail' || 'non_field_errors':
        put('form', value);
      default:
        put('$key', value);
    }
  });
  return errors;
}

String _messages(Object? value) {
  if (value is String) return value;
  if (value is List) return value.whereType<String>().join(' ');
  return '';
}

/// Panggil [put] untuk tiap pesan di daftar baris. `field` null berarti pesan
/// untuk daftar secara umum (misal "Pilih minimal satu perangkat.").
void _rows(Object? value, void Function(String? field, Object? messages) put) {
  final rows = value is Map
      ? value.values
      : value is List
      ? value
      : const [];
  for (final row in rows) {
    if (row is Map) {
      row.forEach((field, messages) => put('$field', messages));
    } else {
      put(null, row);
    }
  }
}
