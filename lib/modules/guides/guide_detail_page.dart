import 'package:flutter/material.dart';
import 'package:sparein_mobile/modules/guides/guide_widgets.dart';
import 'package:sparein_mobile/modules/guides/repair_guide.dart';

class GuideDetailPage extends StatelessWidget {
  const GuideDetailPage({super.key, required this.guide});

  final RepairGuide guide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail panduan')),
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              if (guide.deviceImageUrl != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 2.2,
                    child: GuideImage(
                      url: guide.deviceImageUrl,
                      icon: Icons.devices_other_outlined,
                      iconSize: 40,
                      label: guide.deviceName,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
              Text(guide.deviceName, style: text.labelLarge),
              const SizedBox(height: 4),
              Semantics(
                header: true,
                child: Text(
                  guide.title,
                  style: text.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GuideFacts(guide: guide),
              if (guide.summary.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text(guide.summary, style: text.bodyLarge),
              ],
              if (guide.warnings.isNotEmpty) ...[
                const SizedBox(height: 24),
                const _SectionTitle('Peringatan keselamatan'),
                for (final warning in guide.warnings)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _SafetyWarningCard(warning: warning),
                  ),
              ],
              const SizedBox(height: 24),
              const _SectionTitle('Langkah perbaikan'),
              if (guide.steps.isEmpty)
                const Text('Langkah perbaikan belum tersedia.')
              else ...[
                if (guide.steps.every((step) => step.detail == null))
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.lock_outline),
                      title: Text(
                        'Masuk untuk membaca penjelasan lengkap setiap langkah.',
                      ),
                    ),
                  ),
                for (final step in guide.steps)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _StepCard(step: step),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        header: true,
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
      ),
    );
  }
}

class _SafetyWarningCard extends StatelessWidget {
  const _SafetyWarningCard({required this.warning});

  final GuideWarning warning;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (label, icon, background, foreground) = switch (warning.level) {
      'danger' => (
        'Bahaya',
        Icons.dangerous_outlined,
        colors.errorContainer,
        colors.onErrorContainer,
      ),
      'caution' => (
        'Perhatian',
        Icons.warning_amber_rounded,
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      _ => (
        'Info',
        Icons.info_outline,
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: foreground),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: foreground,
                    ),
                  ),
                  Text(
                    warning.message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: foreground,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.step});

  final GuideStep step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final detail = step.detail;
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: Text('${step.order}'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(step.title, style: theme.textTheme.titleSmall),
                ),
              ],
            ),
            if (detail != null) ...[
              const SizedBox(height: 10),
              Text(detail),
              if (step.imageUrl != null) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: GuideImage(
                      url: step.imageUrl,
                      icon: Icons.image_outlined,
                      iconSize: 36,
                      label: step.title,
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
