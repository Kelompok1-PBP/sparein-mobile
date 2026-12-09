/// Satu perangkat dari `/api/v1/devices/` (DeviceSerializer di Django).
class Device {
  const Device({
    required this.name,
    required this.slug,
    this.brand = '',
    this.category = '',
    this.categoryName = '',
    this.releaseYear,
    this.imageUrl = '',
    this.summary = '',
    this.repairabilityScore,
  });

  factory Device.fromJson(Map<String, dynamic> json) => Device(
    name: json['name'] as String,
    slug: json['slug'] as String,
    brand: json['brand'] as String? ?? '',
    category: json['category'] as String? ?? '',
    categoryName: json['category_name'] as String? ?? '',
    releaseYear: json['release_year'] as int?,
    imageUrl: json['image_url'] as String? ?? '',
    summary: json['summary'] as String? ?? '',
    repairabilityScore: json['repairability_score'] as int?,
  );

  final String name;
  final String slug;
  final String brand;

  /// Slug kategori, dipakai sebagai filter `category`.
  final String category;
  final String categoryName;
  final int? releaseYear;
  final String imageUrl;
  final String summary;

  /// Skor kemudahan perbaikan 0-10, null kalau belum dinilai.
  final int? repairabilityScore;
}
