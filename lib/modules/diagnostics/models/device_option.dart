/// Perangkat dari `/api/v1/devices/`, cuma field yang dipakai di sini.
class DeviceOption {
  const DeviceOption({
    required this.slug,
    required this.name,
    this.brand = '',
    this.categoryName = '',
    this.imageUrl = '',
  });

  factory DeviceOption.fromJson(Map<String, dynamic> json) => DeviceOption(
    slug: json['slug'] as String,
    name: json['name'] as String,
    brand: json['brand'] as String? ?? '',
    categoryName: json['category_name'] as String? ?? '',
    imageUrl: json['image_url'] as String? ?? '',
  );

  final String slug;
  final String name;
  final String brand;
  final String categoryName;
  final String imageUrl;
}
