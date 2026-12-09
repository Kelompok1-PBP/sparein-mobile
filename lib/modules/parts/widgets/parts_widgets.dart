import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';

/// `185000` -> `Rp185.000`.
String formatRupiah(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}Rp$buffer';
}

/// `Hari ini`, `Kemarin`, atau `N hari lalu`.
String daysAgo(DateTime date, {DateTime? now}) {
  final today = DateUtils.dateOnly(now ?? DateTime.now());
  final days = today.difference(DateUtils.dateOnly(date)).inDays;
  if (days <= 0) return 'Hari ini';
  if (days == 1) return 'Kemarin';
  return '$days hari lalu';
}

class CategoryBadge extends StatelessWidget {
  const CategoryBadge(this.label, {super.key});

  final String label;

  /// Abu netral dari Figma, belum ada di `AppColors`.
  static const _fill = Color(0xFFEEEFF0);

  @override
  Widget build(BuildContext context) {
    // Tanpa `alignment` supaya pill tidak melebar penuh di dalam Column.
    // Tinggi sekitar 24: teks bodyMedium (20) + padding vertikal 2.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: _fill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(fontWeight: FontWeight.w600, color: AppColors.muted),
      ),
    );
  }
}

/// Gambar suku cadang, atau ikon paket kalau `image_url` kosong/gagal dimuat.
/// Kalau [height] diisi, kotaknya selebar kartu (tampilan daftar di Figma).
class PartThumbnail extends StatelessWidget {
  const PartThumbnail({
    super.key,
    required this.imageUrl,
    this.size = 56,
    this.height,
  });

  final String imageUrl;
  final double size;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final width = height == null ? size : double.infinity;
    final boxHeight = height ?? size;
    final placeholder = Icon(
      Icons.inventory_2_outlined,
      size: height == null ? size * 0.5 : 40,
      color: AppColors.blue300,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: width,
        height: boxHeight,
        color: AppColors.blue50,
        alignment: Alignment.center,
        child: imageUrl.isEmpty
            ? placeholder
            : Image.network(
                imageUrl,
                width: width,
                height: boxHeight,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => placeholder,
              ),
      ),
    );
  }
}

/// Label di atas kolom form: teks tebal, `*` merah untuk kolom wajib, atau
/// "(opsional)" abu.
class FieldLabel extends StatelessWidget {
  const FieldLabel(
    this.text, {
    super.key,
    this.required = false,
    this.optional = false,
  });

  final String text;
  final bool required;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text.rich(
        TextSpan(
          text: text,
          children: [
            if (required)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: AppColors.danger),
              ),
            if (optional)
              const TextSpan(
                text: ' (opsional)',
                style: TextStyle(color: AppColors.muted),
              ),
          ],
        ),
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(fontWeight: FontWeight.w600, color: AppColors.ink),
      ),
    );
  }
}

/// Kotak error merah dengan garis kiri, pasangan `InfoNote` dari core.
class DangerNote extends StatelessWidget {
  const DangerNote(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.1),
          borderRadius: const BorderRadius.horizontal(
            right: Radius.circular(8),
          ),
          border: const Border(
            left: BorderSide(color: AppColors.danger, width: 4),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline, size: 18, color: AppColors.danger),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pesan di tengah layar, dipakai untuk state error dan kosong.
class PartsMessage extends StatelessWidget {
  const PartsMessage({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: scheme.outline),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

/// [PartsMessage] yang tetap bisa ditarik untuk refresh di dalam
/// [RefreshIndicator].
class ScrollableMessage extends StatelessWidget {
  const ScrollableMessage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(child: child),
        ),
      ),
    );
  }
}
