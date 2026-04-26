import 'package:flutter/material.dart';

import '../models/node_model.dart';

class NodeListItem extends StatelessWidget {
  const NodeListItem({required this.node, super.key});

  final NodeModel node;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(node.status);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: statusColor.withAlpha(32),
          foregroundColor: statusColor,
          child: Text(node.name.isEmpty ? 'N' : node.name[0].toUpperCase()),
        ),
        title: Text(node.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(node.ipAddress),
        trailing: Text(node.status.label),
      ),
    );
  }

  Color _statusColor(NodeStatus status) {
    return switch (status) {
      NodeStatus.normal => Colors.green,
      NodeStatus.warning => Colors.orange,
      NodeStatus.compromised => Colors.red,
      NodeStatus.offline => Colors.grey,
    };
  }
}
