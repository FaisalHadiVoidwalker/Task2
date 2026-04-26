import 'node_model.dart';

class NodeHistory {
  const NodeHistory({required this.status, this.timestamp});

  final NodeStatus status;
  final DateTime? timestamp;

  factory NodeHistory.fromJson(Map<String, dynamic> json) {
    return NodeHistory(
      status: NodeStatus.fromValue(json['status']),
      timestamp: _parseDate(
        json['timestamp'] ?? json['createdAt'] ?? json['updatedAt'],
      ),
    );
  }

  static DateTime? _parseDate(Object? value) {
    if (value == null) {
      return null;
    }

    return DateTime.tryParse(value.toString());
  }
}
