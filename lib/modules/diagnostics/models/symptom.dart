import 'package:json_annotation/json_annotation.dart';

part 'symptom.g.dart';

/// Gejala satu perangkat, sama kayak SymptomSerializer.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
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

  factory Symptom.fromJson(Map<String, dynamic> json) =>
      _$SymptomFromJson(json);

  final int id;
  final String title;
  final String slug;
  @JsonKey(defaultValue: '')
  final String description;

  /// low / medium / high
  @JsonKey(defaultValue: 'medium')
  final String severity;
  @JsonKey(defaultValue: '')
  final String severityLabel;

  /// slug perangkatnya
  @JsonKey(defaultValue: '')
  final String device;
  @JsonKey(defaultValue: '')
  final String deviceName;
}
