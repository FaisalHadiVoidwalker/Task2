import 'package:flutter/material.dart';

import '../models/node_model.dart';
import '../providers/node_provider.dart';
import 'status_badge.dart';

class StatusSummaryCard extends StatelessWidget {
  const StatusSummaryCard({required this.provider, super.key});

  final NodeProvider provider;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.monitor_heart_outlined,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ringkasan Status',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${provider.totalNodes} node terpantau',
                        style: textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 520;
                final itemWidth = isWide
                    ? (constraints.maxWidth - 32) / 5
                    : (constraints.maxWidth - 12) / 2;

                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _SummaryItem(
                      label: 'Total',
                      value: provider.totalNodes,
                      color: Theme.of(context).colorScheme.primary,
                      icon: Icons.devices_other_outlined,
                      width: itemWidth,
                    ),
                    _SummaryItem(
                      label: 'Normal',
                      value: provider.normalCount,
                      color: statusColor(NodeStatus.normal),
                      icon: statusIcon(NodeStatus.normal),
                      width: itemWidth,
                    ),
                    _SummaryItem(
                      label: 'Warning',
                      value: provider.warningCount,
                      color: statusColor(NodeStatus.warning),
                      icon: statusIcon(NodeStatus.warning),
                      width: itemWidth,
                    ),
                    _SummaryItem(
                      label: 'Compromised',
                      value: provider.compromisedCount,
                      color: statusColor(NodeStatus.compromised),
                      icon: statusIcon(NodeStatus.compromised),
                      width: itemWidth,
                    ),
                    _SummaryItem(
                      label: 'Offline',
                      value: provider.offlineCount,
                      color: statusColor(NodeStatus.offline),
                      icon: statusIcon(NodeStatus.offline),
                      width: itemWidth,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    required this.width,
  });

  final String label;
  final int value;
  final Color color;
  final IconData icon;
  final double width;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      label: '$label: $value node',
      child: ExcludeSemantics(
        child: SizedBox(
          width: width,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withAlpha(18),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withAlpha(48)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(height: 10),
                Text(
                  value.toString(),
                  style: textTheme.headlineSmall?.copyWith(
                    color: const Color(0xFF0F172A),
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium?.copyWith(
                    color: const Color(0xFF475569),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
