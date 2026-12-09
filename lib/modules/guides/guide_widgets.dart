import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/modules/guides/repair_guide.dart';

// Warna panduan sekarang ikut tema global (lib/core/theme), biar sama
// dengan modul lain dan Figma.
ThemeData guideTheme(BuildContext context) => Theme.of(context);

class GuideSection extends StatelessWidget {
  const GuideSection({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class GuideDifficultyBadge extends StatelessWidget {
  const GuideDifficultyBadge({super.key, required this.difficulty});

  final GuideDifficulty difficulty;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tone = switch (difficulty) {
      GuideDifficulty.veryEasy || GuideDifficulty.easy => Colors.green,
      GuideDifficulty.moderate => Colors.amber,
      GuideDifficulty.difficult || GuideDifficulty.veryDifficult => Colors.red,
    };
    final foreground = dark
        ? tone.shade100
        : (tone == Colors.amber ? const Color(0xFF7A4200) : tone.shade900);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? tone.shade900.withValues(alpha: 0.45) : tone.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        child: Text(
          difficulty.label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: foreground, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class GuideFacts extends StatelessWidget {
  const GuideFacts({
    super.key,
    required this.guide,
    this.showDifficulty = true,
  });

  final RepairGuide guide;
  final bool showDifficulty;

  @override
  Widget build(BuildContext context) {
    final difficulty = guide.difficulty;
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        if (showDifficulty && difficulty != null)
          GuideDifficultyBadge(difficulty: difficulty),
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
