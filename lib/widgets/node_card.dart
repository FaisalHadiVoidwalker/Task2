import 'package:flutter/material.dart';

import '../models/node_model.dart';
import 'status_badge.dart';

class NodeCard extends StatelessWidget {
  const NodeCard({
    required this.node,
    required this.enabled,
    required this.isUpdating,
    required this.onStatusChanged,
    this.onTap,
    super.key,
  });

  final NodeModel node;
  final bool enabled;
  final bool isUpdating;
  final ValueChanged<NodeStatus> onStatusChanged;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(node.status);
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      container: true,
      label:
          'Node ${node.name.isEmpty ? 'tanpa nama' : node.name}, '
          'IP ${node.ipAddress.isEmpty ? 'tidak tersedia' : node.ipAddress}, '
          'status ${node.status.label}',
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withAlpha(24),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(statusIcon(node.status), color: color),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        node.name.isEmpty ? 'Node tanpa nama' : node.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.lan_outlined,
                            size: 16,
                            color: Color(0xFF64748B),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              node.ipAddress.isEmpty
                                  ? 'IP tidak tersedia'
                                  : node.ipAddress,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                isUpdating
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : _StatusMenu(
                        value: node.status,
                        enabled: enabled,
                        onChanged: onStatusChanged,
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusMenu extends StatelessWidget {
  const _StatusMenu({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final NodeStatus value;
  final bool enabled;
  final ValueChanged<NodeStatus> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Ubah status node',
      button: true,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<NodeStatus>(
          value: value,
          borderRadius: BorderRadius.circular(8),
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          onChanged: enabled
              ? (status) {
                  if (status == null || status == value) {
                    return;
                  }

                  onChanged(status);
                }
              : null,
          selectedItemBuilder: (context) {
            return NodeStatus.values.map((status) {
              return Align(
                alignment: Alignment.centerRight,
                child: StatusBadge(status: status, compact: true),
              );
            }).toList();
          },
          items: NodeStatus.values.map((status) {
            return DropdownMenuItem<NodeStatus>(
              value: status,
              child: StatusBadge(status: status, compact: true),
            );
          }).toList(),
        ),
      ),
    );
  }
}
