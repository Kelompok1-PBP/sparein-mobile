import 'package:material_ui/material_ui.dart';

/// Label keparahan, warnanya ngikut web.
class SeverityChip extends StatelessWidget {
  const SeverityChip({required this.severity, required this.label, super.key});

  /// low / medium / high
  final String severity;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = switch (severity) {
      'low' => const Color(0xFF16A34A),
      'high' => const Color(0xFFDC2626),
      _ => const Color(0xFFD97706),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
