/// Gejala satu perangkat, sama kayak SymptomSerializer.
class Symptom {
  const Symptom({
    required this.id,
    required this.title,
    required this.slug,
    this.description = '',
    this.severity = 'medium',
    this.severityLabel = '',
    this.device = '',
    this.deviceName = '',
  });

  factory Symptom.fromJson(Map<String, dynamic> json) => Symptom(
    id: (json['id'] as num).toInt(),
    title: json['title'] as String,
    slug: json['slug'] as String,
    description: json['description'] as String? ?? '',
    severity: json['severity'] as String? ?? 'medium',
    severityLabel: json['severity_label'] as String? ?? '',
    device: json['device'] as String? ?? '',
    deviceName: json['device_name'] as String? ?? '',
  );

  final int id;
  final String title;
  final String slug;
  final String description;

  /// low / medium / high
  final String severity;
  final String severityLabel;

  /// slug perangkatnya
  final String device;
  final String deviceName;
}
