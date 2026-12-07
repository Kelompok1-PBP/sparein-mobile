import 'package:flutter/material.dart';
import 'package:sparein_mobile/modules/guides/repair_guide.dart';

class GuideFacts extends StatelessWidget {
  const GuideFacts({super.key, required this.guide});

  final RepairGuide guide;

  @override
  Widget build(BuildContext context) {
    final difficulty = guide.difficulty;
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        if (difficulty != null)
          _Fact(icon: Icons.signal_cellular_alt, label: difficulty.label),
        _Fact(icon: Icons.schedule_outlined, label: '${guide.minutes} menit'),
        if (guide.steps.isNotEmpty)
          _Fact(
            icon: Icons.format_list_numbered,
            label: '${guide.steps.length} langkah',
          ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.primary),
        const SizedBox(width: 5),
        Text(label, style: theme.textTheme.labelMedium),
      ],
    );
  }
}

class GuideImage extends StatelessWidget {
  const GuideImage({
    super.key,
    required this.url,
    required this.icon,
    required this.iconSize,
    this.label,
  });

  final String? url;
  final IconData icon;
  final double iconSize;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: colors.primaryContainer,
      child: Center(
        child: Icon(icon, size: iconSize, color: colors.onPrimaryContainer),
      ),
    );
    final uri = Uri.tryParse(url ?? '');
    if (uri == null ||
        !uri.hasAuthority ||
        !['http', 'https'].contains(uri.scheme)) {
      return placeholder;
    }

    return Image.network(
      uri.toString(),
      fit: BoxFit.cover,
      semanticLabel: label,
      excludeFromSemantics: label == null,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        return frame == null ? placeholder : child;
      },
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
  }
}
