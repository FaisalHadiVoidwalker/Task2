enum NodeStatus {
  normal('normal', 'Normal'),
  warning('warning', 'Warning'),
  compromised('compromised', 'Compromised'),
  offline('offline', 'Offline');

  const NodeStatus(this.value, this.label);

  final String value;
  final String label;

  static NodeStatus fromValue(Object? value) {
    final normalized = value?.toString().toLowerCase().trim();

    return NodeStatus.values.firstWhere(
      (status) => status.value == normalized,
      orElse: () => NodeStatus.offline,
    );
  }
}

class NodeModel {
  const NodeModel({
    required this.id,
    required this.name,
    required this.ipAddress,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String name;
  final String ipAddress;
  final NodeStatus status;
  final DateTime? createdAt;

  factory NodeModel.fromJson(Map<String, dynamic> json) {
    final source = _normalizeSource(json);

    return NodeModel(
      id: _readString(source, const ['id', '_id', 'nodeId', 'node_id']),
      name: _readString(source, const ['name', 'nodeName', 'node_name']),
      ipAddress: _readString(source, const [
        'ip_address',
        'ipAddress',
        'ip',
        'address',
        'host',
      ]),
      status: NodeStatus.fromValue(
        _readValue(source, const ['status', 'nodeStatus', 'node_status']),
      ),
      createdAt: _parseDate(
        _readValue(source, const [
          'created_at',
          'createdAt',
          'created',
          'timestamp',
        ]),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'name': name,
      'ipAddress': ipAddress,
      'status': status.value,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    };
  }

  static DateTime? _parseDate(Object? value) {
    if (value == null) {
      return null;
    }

    return DateTime.tryParse(value.toString());
  }

  static Map<String, dynamic> _normalizeSource(Map<String, dynamic> json) {
    final candidates = [
      json,
      _asMap(json['data']),
      _asMap(json['node']),
      _asMap(_asMap(json['data'])?['node']),
    ];

    for (final candidate in candidates) {
      if (candidate != null && candidate.isNotEmpty) {
        return candidate;
      }
    }

    return json;
  }

  static Map<String, dynamic>? _asMap(Object? value) {
    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return null;
  }

  static Object? _readValue(Map<String, dynamic> source, List<String> keys) {
    for (final key in keys) {
      final value = source[key];
      if (value != null) {
        return value;
      }
    }

    return null;
  }

  static String _readString(Map<String, dynamic> source, List<String> keys) {
    final value = _readValue(source, keys);
    if (value == null) {
      return '';
    }

    return value.toString();
  }
}

class NodeHistoryEntry {
  const NodeHistoryEntry({required this.status, this.timestamp});

  final NodeStatus status;
  final DateTime? timestamp;

  factory NodeHistoryEntry.fromJson(Map<String, dynamic> json) {
    return NodeHistoryEntry(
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
