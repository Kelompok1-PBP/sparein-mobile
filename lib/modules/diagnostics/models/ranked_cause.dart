/// Hasil `/api/v1/diagnose/`, urutannya udah dari server.
class RankedCause {
  const RankedCause({
    required this.title,
    required this.likelihood,
    this.likelihoodLabel = '',
    this.note = '',
  });

  factory RankedCause.fromJson(Map<String, dynamic> json) => RankedCause(
    title: json['title'] as String,
    likelihood: json['likelihood'] as String,
    likelihoodLabel: json['likelihood_label'] as String? ?? '',
    note: json['note'] as String? ?? '',
  );

  final String title;

  /// high / medium / low
  final String likelihood;
  final String likelihoodLabel;
  final String note;
}
