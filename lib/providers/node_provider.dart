import 'package:flutter/foundation.dart';

import '../models/node_history_model.dart';
import '../models/node_model.dart';
import '../services/node_service.dart';
import 'auth_provider.dart';

enum NodeLoadState { initial, loading, loaded, error }

class NodeProvider extends ChangeNotifier {
  NodeProvider(this._nodeService, this._authProvider);

  final NodeService _nodeService;
  final AuthProvider _authProvider;

  NodeLoadState _state = NodeLoadState.initial;
  List<NodeModel> _nodes = const [];
  String? _errorMessage;
  bool _isFetching = false;
  bool _isMutating = false;
  String? _updatingNodeId;
  String _filter = 'all';
  NodeLoadState _historyState = NodeLoadState.initial;
  List<NodeHistory> _history = const [];
  String? _historyError;
  String? _historyNodeId;
  bool _isFetchingHistory = false;

  NodeLoadState get state => _state;
  List<NodeModel> get nodes => _nodes;
  List<NodeModel> get filteredNodes {
    if (_filter == 'all') {
      return nodes;
    }

    return nodes
        .where((node) => node.status.value == _filter)
        .toList(growable: false);
  }

  String? get errorMessage => _errorMessage;
  bool get isFetching => _isFetching;
  bool get isMutating => _isMutating;
  bool get isBusy => _isFetching || _isMutating;
  String? get updatingNodeId => _updatingNodeId;
  String get filter => _filter;
  NodeLoadState get historyState => _historyState;
  List<NodeHistory> get history => _history;
  String? get historyError => _historyError;
  String? get historyNodeId => _historyNodeId;
  bool get isFetchingHistory => _isFetchingHistory;

  int get totalNodes => _nodes.length;
  int get normalCount => _countByStatus(NodeStatus.normal);
  int get warningCount => _countByStatus(NodeStatus.warning);
  int get compromisedCount => _countByStatus(NodeStatus.compromised);
  int get offlineCount => _countByStatus(NodeStatus.offline);

  Future<void> fetchNodes({bool showLoading = true}) async {
    if (_isFetching) {
      return;
    }

    _isFetching = true;
    if (showLoading || _state == NodeLoadState.initial) {
      _state = NodeLoadState.loading;
      _errorMessage = null;
      notifyListeners();
    } else {
      notifyListeners();
    }

    try {
      final token = _authProvider.token;

      if (token == null || token.isEmpty) {
        _nodes = const [];
        _state = NodeLoadState.error;
        _errorMessage = 'Sesi berakhir. Silakan login kembali.';
        return;
      }

      final result = await _nodeService.getNodes(token: token);

      if (result.success && result.data is List<NodeModel>) {
        _nodes = result.data as List<NodeModel>;
        _state = NodeLoadState.loaded;
        _errorMessage = null;
      } else {
        _nodes = const [];
        _state = NodeLoadState.error;
        _errorMessage = result.message ?? 'Terjadi kesalahan';
      }
    } catch (_) {
      _nodes = const [];
      _state = NodeLoadState.error;
      _errorMessage = 'Terjadi kesalahan';
    } finally {
      _isFetching = false;
      notifyListeners();
    }
  }

  Future<bool> addNode({
    required String name,
    required String ipAddress,
    required NodeStatus status,
  }) async {
    if (_isMutating) {
      return false;
    }

    final token = _authProvider.token;

    if (token == null || token.isEmpty) {
      _setError('Sesi berakhir. Silakan login kembali.');
      return false;
    }

    _isMutating = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _nodeService.createNode(
        token: token,
        name: name,
        ipAddress: ipAddress,
        status: status,
      );

      if (!result.success) {
        _setError(result.message ?? 'Terjadi kesalahan');
        return false;
      }

      await fetchNodes(showLoading: false);
      return true;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<bool> updateStatus({
    required String id,
    required NodeStatus status,
  }) async {
    if (_isMutating) {
      return false;
    }

    final token = _authProvider.token;

    if (token == null || token.isEmpty) {
      _setError('Sesi berakhir. Silakan login kembali.');
      return false;
    }

    _isMutating = true;
    _updatingNodeId = id;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _nodeService.updateNodeStatus(
        token: token,
        id: id,
        status: status,
      );

      if (!result.success) {
        _setError(result.message ?? 'Terjadi kesalahan');
        return false;
      }

      await fetchNodes(showLoading: false);
      return true;
    } finally {
      _isMutating = false;
      _updatingNodeId = null;
      notifyListeners();
    }
  }

  Future<void> fetchHistory(String nodeId) async {
    if (_isFetchingHistory && _historyNodeId == nodeId) {
      return;
    }

    final token = _authProvider.token;

    _isFetchingHistory = true;
    _historyNodeId = nodeId;
    _historyState = NodeLoadState.loading;
    _historyError = null;
    _history = const [];
    notifyListeners();

    try {
      if (token == null || token.isEmpty) {
        _historyState = NodeLoadState.error;
        _historyError = 'Sesi berakhir. Silakan login kembali.';
        return;
      }

      final result = await _nodeService.getNodeHistory(
        token: token,
        id: nodeId,
      );

      if (result.success && result.data is List<NodeHistory>) {
        _history = result.data as List<NodeHistory>;
        _historyState = NodeLoadState.loaded;
        _historyError = null;
      } else {
        _history = const [];
        _historyState = NodeLoadState.error;
        _historyError = result.message ?? 'Terjadi kesalahan';
      }
    } catch (_) {
      _history = const [];
      _historyState = NodeLoadState.error;
      _historyError = 'Terjadi kesalahan';
    } finally {
      _isFetchingHistory = false;
      notifyListeners();
    }
  }

  void setFilter(String value) {
    if (_filter == value) {
      return;
    }

    _filter = value;
    notifyListeners();
  }

  void clearHistory() {
    _historyState = NodeLoadState.initial;
    _history = const [];
    _historyError = null;
    _historyNodeId = null;
    _isFetchingHistory = false;
    notifyListeners();
  }

  void reset() {
    _state = NodeLoadState.initial;
    _nodes = const [];
    _errorMessage = null;
    _isFetching = false;
    _isMutating = false;
    _updatingNodeId = null;
    _filter = 'all';
    _historyState = NodeLoadState.initial;
    _history = const [];
    _historyError = null;
    _historyNodeId = null;
    _isFetchingHistory = false;
    notifyListeners();
  }

  bool isUpdatingNode(String id) {
    return _updatingNodeId == id;
  }

  int _countByStatus(NodeStatus status) {
    return _nodes.where((node) => node.status == status).length;
  }

  void _setError(String message) {
    _errorMessage = message;
    _state = NodeLoadState.error;
    notifyListeners();
  }
}
