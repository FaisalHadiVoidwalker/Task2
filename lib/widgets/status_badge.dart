import 'package:flutter/material.dart';

import '../models/node_model.dart';

Color statusColor(NodeStatus status) {
  return switch (status) {
    NodeStatus.normal => const Color(0xFF16A34A),
    NodeStatus.warning => const Color(0xFFF59E0B),
    NodeStatus.compromised => const Color(0xFFDC2626),
    NodeStatus.offline => const Color(0xFF64748B),
  };
}

IconData statusIcon(NodeStatus status) {
  return switch (status) {
    NodeStatus.normal => Icons.check_circle_outline,
    NodeStatus.warning => Icons.warning_amber_outlined,
    NodeStatus.compromised => Icons.gpp_bad_outlined,
    NodeStatus.offline => Icons.power_settings_new_outlined,
  };
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.status, this.compact = false, super.key});

  final NodeStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);

    return Semantics(
      label: 'Status ${status.label}',
      child: ExcludeSemantics(
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 10,
            vertical: compact ? 5 : 7,
          ),
          decoration: BoxDecoration(
            color: color.withAlpha(28),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: color.withAlpha(72)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(statusIcon(status), size: compact ? 14 : 16, color: color),
              const SizedBox(width: 6),
              Text(
                status.label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
