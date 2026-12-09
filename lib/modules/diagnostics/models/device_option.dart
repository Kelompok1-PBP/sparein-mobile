import 'package:json_annotation/json_annotation.dart';

part 'device_option.g.dart';

/// Perangkat dari `/api/v1/devices/`, cuma field yang dipakai di sini.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class DeviceOption {
  const DeviceOption({
    required this.slug,
    required this.name,
    this.brand = '',
    this.categoryName = '',
    this.imageUrl = '',
  });

  factory DeviceOption.fromJson(Map<String, dynamic> json) =>
      _$DeviceOptionFromJson(json);

  final String slug;
  final String name;
  @JsonKey(defaultValue: '')
  final String brand;
  @JsonKey(defaultValue: '')
  final String categoryName;
  @JsonKey(defaultValue: '')
  final String imageUrl;
}
