import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/device_snapshot.dart';

Color severityColor(Severity s) => switch (s) {
      Severity.info => AppColors.emerald,
      Severity.warning => AppColors.warning,
      Severity.critical => AppColors.danger,
    };

IconData severityIcon(Severity s) => switch (s) {
      Severity.info => Icons.check_circle_outline,
      Severity.warning => Icons.warning_amber_rounded,
      Severity.critical => Icons.error_outline,
    };

/// Dark glass-like card used across all screens.
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.glow = false});

  final Widget child;
  final EdgeInsets padding;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: glow ? AppColors.emerald.withValues(alpha: 0.5) : AppColors.border),
        boxShadow: glow
            ? [BoxShadow(color: AppColors.emerald.withValues(alpha: 0.15), blurRadius: 24, spreadRadius: 1)]
            : null,
      ),
      child: child,
    );
  }
}

/// Shown instead of a number when the OS does not expose a metric.
class UnavailableNote extends StatelessWidget {
  const UnavailableNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.lock_outline, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5, height: 1.35)),
        ),
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
        child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      );
}

class FindingTile extends StatelessWidget {
  const FindingTile(this.finding, {super.key});
  final Finding finding;

  @override
  Widget build(BuildContext context) {
    final c = severityColor(finding.severity);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(severityIcon(finding.severity), color: c, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(finding.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(finding.detail, style: const TextStyle(color: AppColors.textSecondary, height: 1.35)),
                if (finding.action != null) ...[
                  const SizedBox(height: 6),
                  Text('→ ${finding.action}', style: TextStyle(color: c, fontWeight: FontWeight.w600, height: 1.35)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated circular gauge. [fraction] null => shows "—" with no fake arc.
class RingGauge extends StatelessWidget {
  const RingGauge({super.key, required this.fraction, required this.label, this.size = 96, this.color = AppColors.emerald});

  final double? fraction;
  final String label;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: fraction ?? 0),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: fraction == null ? 0 : v,
                strokeWidth: 8,
                strokeCap: StrokeCap.round,
                backgroundColor: AppColors.border,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(fraction == null ? '—' : '${(v * 100).round()}%',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
