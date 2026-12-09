import 'package:json_annotation/json_annotation.dart';

part 'ranked_cause.g.dart';

/// Hasil `/api/v1/diagnose/`, urutannya udah dari server.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class RankedCause {
  const RankedCause({
    required this.title,
    required this.likelihood,
    this.likelihoodLabel = '',
    this.note = '',
  });

  factory RankedCause.fromJson(Map<String, dynamic> json) =>
      _$RankedCauseFromJson(json);

  final String title;

  /// high / medium / low
  final String likelihood;
  @JsonKey(defaultValue: '')
  final String likelihoodLabel;
  @JsonKey(defaultValue: '')
  final String note;
}
