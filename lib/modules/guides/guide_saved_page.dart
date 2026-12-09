import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/modules/guides/guide_catalog_card.dart';
import 'package:sparein_mobile/modules/guides/guide_widgets.dart';
import 'package:sparein_mobile/modules/guides/repair_guide.dart';

class GuideSavedPage extends StatefulWidget {
  const GuideSavedPage({
    super.key,
    required this.guides,
    required this.isSaved,
    required this.open,
    required this.remove,
  });

  final List<RepairGuide> guides;
  final bool Function(int) isSaved;
  final Future<void> Function(RepairGuide) open;
  final Future<bool?> Function(int) remove;

  @override
  State<GuideSavedPage> createState() => _GuideSavedPageState();
}

class _GuideSavedPageState extends State<GuideSavedPage> {
  Future<void> _remove(int id) async {
    await widget.remove(id);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = guideTheme(context);
    final guides = widget.guides
        .where((guide) => widget.isSaved(guide.id))
        .toList();
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Panduan Tersimpan')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: guides.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Panduan yang kamu tandai buat dibaca lagi.'),
                      const SizedBox(height: 8),
                      Text(
                        '${guides.length} panduan tersimpan',
                        style: theme.textTheme.labelLarge,
                      ),
                      if (guides.isEmpty)
                        OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cari panduan'),
                        ),
                    ],
                  );
                }
                final guide = guides[index - 1];
                return Column(
                  key: ValueKey(guide.id),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GuideCatalogCard(
                      guide: guide,
                      saved: true,
                      open: () async {
                        await widget.open(guide);
                        if (mounted) setState(() {});
                      },
                      toggleSaved: () => _remove(guide.id),
                    ),
                    TextButton(
                      onPressed: () => _remove(guide.id),
                      child: const Text('Hapus dari simpanan'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
