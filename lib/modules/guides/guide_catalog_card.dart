import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/modules/guides/guide_widgets.dart';
import 'package:sparein_mobile/modules/guides/repair_guide.dart';

class GuideCatalogCard extends StatelessWidget {
  const GuideCatalogCard({
    super.key,
    required this.guide,
    required this.saved,
    required this.open,
    required this.toggleSaved,
  });

  final RepairGuide guide;
  final bool saved;
  final VoidCallback open;
  final VoidCallback toggleSaved;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final difficulty = guide.difficulty;
    return Card.outlined(
      color: theme.colorScheme.surface,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: AspectRatio(
                      aspectRatio: 2.3,
                      child: GuideImage(
                        url: guide.deviceImageUrl,
                        icon: Icons.build_outlined,
                        iconSize: 38,
                      ),
                    ),
                  ),
                  if (difficulty != null)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: GuideDifficultyBadge(difficulty: difficulty),
                    ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: IconButton.filledTonal(
                      style: IconButton.styleFrom(
                        backgroundColor: theme.colorScheme.surface,
                      ),
                      tooltip: saved ? 'Hapus dari simpanan' : 'Simpan panduan',
                      onPressed: toggleSaved,
                      icon: Icon(
                        saved ? Icons.bookmark : Icons.bookmark_border,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                guide.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (!guide.published) const Text('Draf'),
              const SizedBox(height: 4),
              Text(
                guide.deviceName,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              GuideFacts(guide: guide, showDifficulty: false),
            ],
          ),
        ),
      ),
    );
  }
}
