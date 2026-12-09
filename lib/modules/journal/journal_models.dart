import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/modules/journal/journal_formatting.dart';
import 'package:sparein_mobile/modules/journal/journal_theme.dart';

enum RepairStatus {
  planned('planned', 'Direncanakan'),
  inProgress('in_progress', 'Sedang dikerjakan'),
  succeeded('succeeded', 'Berhasil'),
  failed('failed', 'Gagal');

  const RepairStatus(this.value, this.label);

  final String value;
  final String label;

  static RepairStatus fromValue(String? value) {
    for (final status in RepairStatus.values) {
      if (status.value == value) {
        return status;
      }
    }
    return RepairStatus.planned;
  }

  IconData get icon {
    switch (this) {
      case RepairStatus.planned:
        return Icons.calendar_today_outlined;
      case RepairStatus.inProgress:
        return Icons.build_outlined;
      case RepairStatus.succeeded:
        return Icons.check_circle_outline;
      case RepairStatus.failed:
        return Icons.cancel_outlined;
    }
  }

  Color get textColor {
    switch (this) {
      case RepairStatus.planned:
        return JournalColors.muted;
      case RepairStatus.inProgress:
        return JournalColors.blue700;
      case RepairStatus.succeeded:
        return JournalColors.successText;
      case RepairStatus.failed:
        return JournalColors.dangerText;
    }
  }

  Color get backgroundColor {
    switch (this) {
      case RepairStatus.planned:
        return JournalColors.mutedBg;
      case RepairStatus.inProgress:
        return JournalColors.inProgressBg;
      case RepairStatus.succeeded:
        return JournalColors.successBg;
      case RepairStatus.failed:
        return JournalColors.dangerBg;
    }
  }
}

class ImpactStats {
  const ImpactStats({
    required this.repairs,
    required this.wasteAvoidedKg,
    required this.costAvoided,
  });

  factory ImpactStats.fromJson(Map<String, dynamic> json) => ImpactStats(
    repairs: (json['repairs'] as num?)?.toInt() ?? 0,
    wasteAvoidedKg: (json['waste_avoided_kg'] as num?)?.toDouble() ?? 0,
    costAvoided: (json['cost_avoided'] as num?)?.toInt() ?? 0,
  );

  final int repairs;
  final double wasteAvoidedKg;
  final int costAvoided;
}

class JournalSummary {
  const JournalSummary({
    required this.summary,
    required this.site,
    required this.byStatus,
  });

  factory JournalSummary.fromJson(Map<String, dynamic> json) {
    final rawSummary = json['summary'] as Map<String, dynamic>?;
    final rawByStatus = json['by_status'] as Map<String, dynamic>?;
    return JournalSummary(
      summary: rawSummary == null ? null : ImpactStats.fromJson(rawSummary),
      site: ImpactStats.fromJson(json['site'] as Map<String, dynamic>),
      byStatus: rawByStatus == null
          ? null
          : {
              for (final entry in rawByStatus.entries)
                entry.key: (entry.value as num).toInt(),
            },
    );
  }

  final ImpactStats? summary;
  final ImpactStats site;
  final Map<String, int>? byStatus;

  bool get isVisitor => summary == null;

  int get totalLogs {
    final counts = byStatus;
    if (counts == null) {
      return 0;
    }
    return counts.values.fold(0, (sum, n) => sum + n);
  }

  int countFor(String key) {
    if (key.isEmpty) {
      return totalLogs;
    }
    return byStatus?[key] ?? 0;
  }
}

class LogImpact {
  const LogImpact({required this.wasteAvoidedKg, required this.costAvoided});

  factory LogImpact.fromJson(Map<String, dynamic> json) => LogImpact(
    wasteAvoidedKg: (json['waste_avoided_kg'] as num?)?.toDouble() ?? 0,
    costAvoided: (json['cost_avoided'] as num?)?.toInt() ?? 0,
  );

  final double wasteAvoidedKg;
  final int costAvoided;
}

class RepairLogItem {
  const RepairLogItem({
    required this.id,
    required this.title,
    required this.status,
    required this.statusLabel,
    required this.costSpent,
    required this.notes,
    required this.repairedAt,
    required this.device,
    required this.deviceName,
    required this.guide,
    required this.guideTitle,
    required this.impact,
    required this.impactBasis,
    required this.impactComputedAt,
  });

  factory RepairLogItem.fromJson(Map<String, dynamic> json) {
    final rawImpact = json['impact'] as Map<String, dynamic>?;
    return RepairLogItem(
      id: (json['id'] as num).toInt(),
      title: json['title'] as String? ?? '',
      status: RepairStatus.fromValue(json['status'] as String?),
      statusLabel: json['status_label'] as String? ?? '',
      costSpent: (json['cost_spent'] as num?)?.toInt() ?? 0,
      notes: json['notes'] as String? ?? '',
      repairedAt: parseIsoDate(json['repaired_at'] as String?),
      device: json['device'] as String?,
      deviceName: json['device_name'] as String?,
      guide: json['guide'] as String?,
      guideTitle: json['guide_title'] as String?,
      impact: rawImpact == null ? null : LogImpact.fromJson(rawImpact),
      impactBasis: json['impact_basis'] as String?,
      impactComputedAt: parseIsoDate(json['impact_computed_at'] as String?),
    );
  }

  final int id;
  final String title;
  final RepairStatus status;
  final String statusLabel;
  final int costSpent;
  final String notes;
  final DateTime? repairedAt;
  final String? device;
  final String? deviceName;
  final String? guide;
  final String? guideTitle;
  final LogImpact? impact;
  final String? impactBasis;
  final DateTime? impactComputedAt;

  String get relatedSubtitle {
    final deviceText = (deviceName != null && deviceName!.isNotEmpty)
        ? deviceName!
        : 'Perangkat tidak diisi';
    final guideText = (guideTitle != null && guideTitle!.isNotEmpty)
        ? guideTitle!
        : 'Tanpa panduan';
    return '$deviceText · $guideText';
  }
}

class PaginatedLogs {
  const PaginatedLogs({
    required this.count,
    required this.hasNext,
    required this.hasPrevious,
    required this.results,
  });

  factory PaginatedLogs.fromJson(Map<String, dynamic> json) {
    final rawResults = json['results'] as List? ?? const [];
    return PaginatedLogs(
      count: (json['count'] as num?)?.toInt() ?? rawResults.length,
      hasNext: json['next'] != null,
      hasPrevious: json['previous'] != null,
      results: [
        for (final item in rawResults)
          RepairLogItem.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  final int count;
  final bool hasNext;
  final bool hasPrevious;
  final List<RepairLogItem> results;
}

class DeviceOption {
  const DeviceOption({required this.slug, required this.name});

  factory DeviceOption.fromJson(Map<String, dynamic> json) =>
      DeviceOption(slug: json['slug'] as String, name: json['name'] as String);

  final String slug;
  final String name;
}

class GuideOption {
  const GuideOption({
    required this.slug,
    required this.title,
    required this.device,
    required this.deviceName,
  });

  factory GuideOption.fromJson(Map<String, dynamic> json) => GuideOption(
    slug: json['slug'] as String,
    title: json['title'] as String,
    device: json['device'] as String?,
    deviceName: json['device_name'] as String?,
  );

  final String slug;
  final String title;
  final String? device;
  final String? deviceName;
}

class GuidePrefill {
  const GuidePrefill({
    required this.guide,
    required this.guideTitle,
    required this.device,
    required this.deviceName,
    required this.title,
    required this.status,
  });

  factory GuidePrefill.fromJson(Map<String, dynamic> json) => GuidePrefill(
    guide: json['guide'] as String,
    guideTitle: json['guide_title'] as String,
    device: json['device'] as String?,
    deviceName: json['device_name'] as String?,
    title: json['title'] as String? ?? '',
    status: RepairStatus.fromValue(json['status'] as String?),
  );

  final String guide;
  final String guideTitle;
  final String? device;
  final String? deviceName;
  final String title;
  final RepairStatus status;
}

class JournalOptions {
  const JournalOptions({
    required this.devices,
    required this.guides,
    this.prefill,
  });

  factory JournalOptions.fromJson(Map<String, dynamic> json) {
    final rawPrefill = json['prefill'] as Map<String, dynamic>?;
    return JournalOptions(
      devices: [
        for (final item in (json['devices'] as List? ?? const []))
          DeviceOption.fromJson(item as Map<String, dynamic>),
      ],
      guides: [
        for (final item in (json['guides'] as List? ?? const []))
          GuideOption.fromJson(item as Map<String, dynamic>),
      ],
      prefill: rawPrefill == null ? null : GuidePrefill.fromJson(rawPrefill),
    );
  }

  final List<DeviceOption> devices;
  final List<GuideOption> guides;
  final GuidePrefill? prefill;
}

class RepairLogInput {
  const RepairLogInput({
    required this.title,
    required this.status,
    required this.repairedAt,
    required this.costSpent,
    this.guide,
    this.device,
    this.notes = '',
  });

  final String title;
  final RepairStatus status;
  final DateTime repairedAt;
  final int costSpent;
  final String? guide;
  final String? device;
  final String notes;

  Map<String, dynamic> toJson() => {
    'title': title.trim(),
    'status': status.value,
    'guide': guide,
    'device': device,
    'repaired_at': formatIsoDate(repairedAt),
    'cost_spent': costSpent,
    'notes': notes,
  };
}

class StatusUpdateResult {
  const StatusUpdateResult({
    required this.log,
    required this.summary,
    required this.byStatus,
  });

  factory StatusUpdateResult.fromJson(Map<String, dynamic> json) {
    final rawByStatus = json['by_status'] as Map<String, dynamic>? ?? const {};
    return StatusUpdateResult(
      log: RepairLogItem.fromJson(json['log'] as Map<String, dynamic>),
      summary: ImpactStats.fromJson(json['summary'] as Map<String, dynamic>),
      byStatus: {
        for (final entry in rawByStatus.entries)
          entry.key: (entry.value as num).toInt(),
      },
    );
  }

  final RepairLogItem log;
  final ImpactStats summary;
  final Map<String, int> byStatus;
}
