import 'package:sparein_mobile/modules/diagnostics/models/ranked_cause.dart';

/// Sesi diagnosa yang tersimpan di `/api/v1/diagnosis-sessions/`.
class DiagnosisSession {
  const DiagnosisSession({
    required this.id,
    required this.deviceSlug,
    required this.deviceName,
    required this.symptomIds,
    required this.results,
    this.createdAt,
  });

  factory DiagnosisSession.fromJson(Map<String, dynamic> json) {
    return DiagnosisSession(
      id: (json['id'] as num).toInt(),
      deviceSlug: json['device'] as String? ?? '',
      deviceName: json['device_name'] as String? ?? '',
      symptomIds: [
        for (final id in json['symptoms'] as List<dynamic>? ?? const [])
          (id as num).toInt(),
      ],
      results: [
        for (final item in json['results'] as List<dynamic>? ?? const [])
          RankedCause.fromJson(item as Map<String, dynamic>),
      ],
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '')
          ?.toLocal(),
    );
  }

  final int id;
  final String deviceSlug;
  final String deviceName;
  final List<int> symptomIds;
  final List<RankedCause> results;
  final DateTime? createdAt;
}
