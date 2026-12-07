enum GuideDifficulty {
  veryEasy('Very easy', 'Sangat mudah'),
  easy('Easy', 'Mudah'),
  moderate('Moderate', 'Sedang'),
  difficult('Difficult', 'Sulit'),
  veryDifficult('Very difficult', 'Sangat sulit');

  const GuideDifficulty(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static GuideDifficulty? fromApi(Object? value) {
    return values
        .where((difficulty) => difficulty.apiValue == value)
        .firstOrNull;
  }
}

class RepairGuide {
  const RepairGuide({
    required this.id,
    required this.title,
    required this.summary,
    required this.deviceId,
    required this.deviceName,
    required this.deviceImageUrl,
    required this.difficulty,
    required this.minutes,
    required this.warnings,
    required this.steps,
    this.slug,
    this.webPath,
    this.published = true,
  });

  factory RepairGuide.fromJson(Map<String, dynamic> json) {
    final webPath = _nonEmptyString(json['url']);
    final steps =
        (json['steps'] as List<dynamic>? ?? [])
            .map((step) => GuideStep.fromJson(step as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => a.order.compareTo(b.order));

    return RepairGuide(
      id: json['id'] as int,
      title: json['title'] as String,
      summary: json['summary'] as String,
      deviceId: json['device'] as int,
      deviceName: json['device_name'] as String,
      deviceImageUrl: _nonEmptyString(json['device_image_url']),
      difficulty: GuideDifficulty.fromApi(json['difficulty']),
      minutes: json['time_required_minutes'] as int,
      warnings: List.unmodifiable(
        (json['warnings'] as List<dynamic>? ?? []).map(
          (warning) => GuideWarning.fromJson(warning as Map<String, dynamic>),
        ),
      ),
      steps: List.unmodifiable(steps),
      slug: _nonEmptyString(json['slug']),
      webPath: webPath != null && webPath.startsWith('/guides/')
          ? webPath
          : null,
      published: json['published'] as bool? ?? true,
    );
  }

  final int id;
  final String title;
  final String summary;
  final int deviceId;
  final String deviceName;
  final String? deviceImageUrl;
  final GuideDifficulty? difficulty;
  final int minutes;
  final List<GuideWarning> warnings;
  final List<GuideStep> steps;
  final String? slug;
  final String? webPath;
  final bool published;
}

class GuideWarning {
  const GuideWarning({required this.level, required this.message});

  factory GuideWarning.fromJson(Map<String, dynamic> json) => GuideWarning(
    level: json['level'] as String,
    message: json['message'] as String,
  );

  final String level;
  final String message;
}

class GuideStep {
  const GuideStep({
    required this.order,
    required this.title,
    this.detail,
    this.imageUrl,
  });

  factory GuideStep.fromJson(Map<String, dynamic> json) => GuideStep(
    order: json['order'] as int,
    title: json['title'] as String,
    detail: _nonEmptyString(json['detail']),
    imageUrl: _nonEmptyString(json['image_url']),
  );

  final int order;
  final String title;
  final String? detail;
  final String? imageUrl;
}

String? _nonEmptyString(Object? value) {
  return value is String && value.trim().isNotEmpty ? value.trim() : null;
}
