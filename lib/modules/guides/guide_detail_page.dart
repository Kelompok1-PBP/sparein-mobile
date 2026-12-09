import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/modules/guides/guide_session.dart';
import 'package:sparein_mobile/modules/guides/guide_widgets.dart';
import 'package:sparein_mobile/modules/guides/repair_guide.dart';

class GuideDetailPage extends StatefulWidget {
  const GuideDetailPage({
    super.key,
    required this.guide,
    this.saved = false,
    this.toggleSaved,
    this.openJournal,
    this.openWebGuide,
    this.signIn,
    this.loadWebInfo,
    this.openParts,
  });

  final RepairGuide guide;
  final bool saved;
  final Future<bool?> Function()? toggleSaved;
  final VoidCallback? openJournal;
  final VoidCallback? openWebGuide;
  final Future<RepairGuide?> Function()? signIn;
  final Future<GuideWebInfo?> Function()? loadWebInfo;
  final ValueChanged<String>? openParts;

  @override
  State<GuideDetailPage> createState() => _GuideDetailPageState();
}

class _GuideDetailPageState extends State<GuideDetailPage> {
  late RepairGuide _guide = widget.guide;
  late bool _saved = widget.saved;
  late final Future<GuideWebInfo?>? _webInfo = widget.loadWebInfo?.call();

  Future<void> _toggleSaved() async {
    final result = await widget.toggleSaved?.call();
    if (mounted && result != null) setState(() => _saved = result);
  }

  Future<void> _signIn() async {
    final guide = await widget.signIn?.call();
    if (mounted && guide != null) setState(() => _guide = guide);
  }

  @override
  Widget build(BuildContext context) {
    final theme = guideTheme(context);
    final text = theme.textTheme;
    final unlocked = _guide.steps.any((step) => step.detail != null);
    const warningOrder = {'danger': 0, 'caution': 1, 'info': 2};
    final warnings = _guide.warnings.indexed.toList()
      ..sort((a, b) {
        final severity = (warningOrder[a.$2.level] ?? 3).compareTo(
          warningOrder[b.$2.level] ?? 3,
        );
        return severity == 0 ? a.$1.compareTo(b.$1) : severity;
      });

    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Detail panduan')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Text(
                  'Panduan  ›  ${_guide.deviceName}',
                  style: text.labelLarge,
                ),
                const SizedBox(height: 6),
                Semantics(
                  header: true,
                  child: Text(
                    _guide.title,
                    style: text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (!_guide.published) const Text('Draf'),
                const SizedBox(height: 10),
                GuideFacts(guide: _guide),
                if (_guide.summary.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(_guide.summary, style: text.bodyMedium),
                ],
                if (widget.toggleSaved != null) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _toggleSaved,
                    icon: Icon(
                      _saved ? Icons.bookmark : Icons.bookmark_outline,
                    ),
                    label: Text(_saved ? 'Tersimpan' : 'Simpan'),
                  ),
                ],
                if (widget.openJournal != null) _journalButton(),
                const SizedBox(height: 12),
                GuideSection(
                  title: 'Perangkat',
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox.square(
                            dimension: 44,
                            child: GuideImage(
                              url: _guide.deviceImageUrl,
                              icon: Icons.smartphone_outlined,
                              iconSize: 22,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _guide.deviceName,
                            style: text.titleSmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                FutureBuilder<GuideWebInfo?>(
                  future: _webInfo,
                  builder: (context, snapshot) {
                    final info = snapshot.data;
                    if (info == null) return const SizedBox.shrink();
                    final partsPath = info.partsPath;
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          GuideSection(
                            title: 'Alat yang dibutuhkan',
                            children: [
                              if (info.tools.isEmpty)
                                const Text('Tidak ada alat khusus.'),
                              for (final tool in info.tools) Text('• $tool'),
                            ],
                          ),
                          if (partsPath != null &&
                              widget.openParts != null) ...[
                            const SizedBox(height: 8),
                            GuideSection(
                              title: 'Butuh suku cadang?',
                              children: [
                                TextButton(
                                  onPressed: () => widget.openParts!(partsPath),
                                  child: Text(
                                    'Cari suku cadang ${_guide.deviceName}',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                if (widget.openWebGuide != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: widget.openWebGuide,
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text('Lihat sumber dan panduan di web'),
                    ),
                  ),
                if (warnings.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const _SectionTitle('Peringatan keselamatan'),
                  for (final (_, warning) in warnings)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _SafetyWarningCard(warning: warning),
                    ),
                ],
                const SizedBox(height: 16),
                const _SectionTitle('Langkah-langkah'),
                if (_guide.steps.isEmpty)
                  const Text('Langkah perbaikan belum tersedia.'),
                for (final step in _guide.steps)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _StepCard(step: step),
                  ),
                if (_guide.steps.isNotEmpty && !unlocked)
                  GuideSection(
                    title: 'Langkah lengkap untuk anggota',
                    children: [
                      const Text(
                        'Masuk untuk membaca penjelasan lengkap setiap langkah.',
                      ),
                      if (widget.signIn != null)
                        OutlinedButton(
                          onPressed: _signIn,
                          child: const Text('Masuk'),
                        ),
                    ],
                  ),
                if (widget.openJournal != null && unlocked) ...[
                  const SizedBox(height: 12),
                  GuideSection(
                    title: 'Sudah selesai?',
                    children: [
                      const Text(
                        'Catat hasilnya agar dampak perbaikanmu bisa dihitung.',
                      ),
                      _journalButton(),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _journalButton() {
    return FilledButton.icon(
      onPressed: widget.openJournal,
      icon: const Icon(Icons.edit_note),
      label: const Text('Catat perbaikan ini'),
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
        'Hati-hati',
        Icons.warning_amber_rounded,
        theme.brightness == Brightness.dark
            ? Colors.brown.shade900
            : Colors.amber.shade50,
        theme.brightness == Brightness.dark
            ? Colors.amber.shade100
            : Colors.brown.shade900,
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
              const SizedBox(height: 8),
              Text(detail),
            ],
          ],
        ),
      ),
    );
  }
}
