import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';
import 'package:sparein_mobile/modules/diagnostics/models/device_option.dart';
import 'package:sparein_mobile/modules/diagnostics/models/ranked_cause.dart';
import 'package:sparein_mobile/modules/diagnostics/models/symptom.dart';
import 'package:sparein_mobile/modules/diagnostics/widgets/severity_chip.dart';

/// Kotak gambar perangkat. Kalau foto kosong atau gagal dimuat, pakai ikon.
class DeviceThumb extends StatelessWidget {
  const DeviceThumb({this.imageUrl = '', this.size = 56, super.key});

  final String imageUrl;
  final double size;

  static const icon = Icon(Icons.smartphone_outlined, color: AppColors.blue400);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.blue50,
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: imageUrl.isEmpty
          ? icon
          : Image.network(
              imageUrl,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => icon,
            ),
    );
  }
}

/// Satu baris perangkat di daftar pilih perangkat (P20).
class DeviceRow extends StatelessWidget {
  const DeviceRow({required this.device, required this.onTap, super.key});

  final DeviceOption device;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.blue200),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              DeviceThumb(imageUrl: device.imageUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(device.name, style: text.titleMedium),
                    if (device.brand.isNotEmpty)
                      Text(
                        device.brand,
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu kemungkinan penyebab: nomor urut, batang peluang, dan catatan.
class CauseCard extends StatelessWidget {
  const CauseCard({required this.rank, required this.cause, super.key});

  final int rank;
  final RankedCause cause;

  // panjang batang cuma visual, urutannya tetap dari server
  double get _barValue => switch (cause.likelihood) {
    'high' => 0.85,
    'medium' => 0.5,
    _ => 0.25,
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 12,
              backgroundColor: AppColors.blue100,
              child: Text(
                '$rank',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.blue700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(cause.title, style: text.titleMedium),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _barValue,
                      minHeight: 6,
                      color: AppColors.blue500,
                      backgroundColor: AppColors.blue100,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kemungkinan ${cause.likelihoodLabel.toLowerCase()}',
                    style: text.bodySmall,
                  ),
                  if (cause.note.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      cause.note,
                      style: text.bodyMedium?.copyWith(color: AppColors.muted),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu gejala yang bisa dicentang. Pas dicentang, latarnya jadi biru muda.
class SymptomCheckCard extends StatelessWidget {
  const SymptomCheckCard({
    required this.symptom,
    required this.checked,
    required this.onChanged,
    required this.onDetail,
    super.key,
  });

  final Symptom symptom;
  final bool checked;
  final ValueChanged<bool> onChanged;
  final VoidCallback onDetail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: checked ? AppColors.blue50 : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: checked ? AppColors.blue500 : AppColors.blue200,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onChanged(!checked),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: checked,
                onChanged: (value) => onChanged(value ?? false),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(symptom.title, style: text.titleMedium),
                      if (symptom.description.isNotEmpty)
                        Text(
                          symptom.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium?.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      const SizedBox(height: 6),
                      SeverityChip(
                        severity: symptom.severity,
                        label: symptom.severityLabel,
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Detail gejala',
                icon: const Icon(Icons.info_outline, color: AppColors.muted),
                onPressed: onDetail,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
