import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/modules/guides/repair_guide.dart';

ThemeData guideTheme(BuildContext context) {
  final theme = Theme.of(context);
  final dark = theme.brightness == Brightness.dark;
  final colors =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF1581EE),
        brightness: theme.brightness,
      ).copyWith(
        primary: dark ? const Color(0xFF9CCBFF) : const Color(0xFF0A66C9),
        onPrimary: dark ? const Color(0xFF0A2447) : Colors.white,
        primaryContainer: dark
            ? const Color(0xFF10386A)
            : const Color(0xFFEFF7FE),
        onPrimaryContainer: dark
            ? const Color(0xFFD7EBFD)
            : const Color(0xFF0A4FA0),
        surfaceContainerLow: dark
            ? const Color(0xFF151A24)
            : const Color(0xFFF7F9FC),
        surface: dark ? const Color(0xFF171D28) : Colors.white,
        outlineVariant: dark
            ? const Color(0xFF36465C)
            : const Color(0xFFD7E5F6),
      );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide(color: colors.outlineVariant),
  );
  return theme.copyWith(
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surfaceContainerLow,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: shape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: colors.surface,
      border: inputBorder,
      enabledBorder: inputBorder,
    ),
  );
}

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
