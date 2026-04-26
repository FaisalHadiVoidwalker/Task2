import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/node_model.dart';
import '../providers/auth_provider.dart';
import '../providers/node_provider.dart';
import 'auth_gate.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/error_state_view.dart';
import '../widgets/loading_state_view.dart';
import '../widgets/node_list_item.dart';

class NodesScreen extends StatefulWidget {
  const NodesScreen({super.key});

  @override
  State<NodesScreen> createState() => _NodesScreenState();
}

class _NodesScreenState extends State<NodesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }

      _fetchNodes();
    });
  }

  Future<void> _fetchNodes() async {
    await context.read<NodeProvider>().fetchNodes();
  }

  Future<void> _logout() async {
    final authProvider = context.read<AuthProvider>();
    final nodeProvider = context.read<NodeProvider>();
    final navigator = Navigator.of(context);

    await authProvider.logout();
    nodeProvider.reset();

    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthGate()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NodeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nodes'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: provider.state == NodeLoadState.loading
                ? null
                : _fetchNodes,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: switch (provider.state) {
        NodeLoadState.initial || NodeLoadState.loading =>
          const LoadingStateView(message: 'Mengambil data nodes...'),
        NodeLoadState.error => ErrorStateView(
          message: provider.errorMessage ?? 'Gagal mengambil data nodes.',
          onRetry: () {
            _fetchNodes();
          },
        ),
        NodeLoadState.loaded =>
          provider.nodes.isEmpty
              ? EmptyStateView(
                  message: 'Belum ada data nodes.',
                  onRefresh: _fetchNodes,
                )
              : _NodesContent(nodes: provider.nodes, onRefresh: _fetchNodes),
      },
    );
  }
}

class _NodesContent extends StatelessWidget {
  const _NodesContent({required this.nodes, required this.onRefresh});

  final List<NodeModel> nodes;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: nodes.length,
        itemBuilder: (context, index) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == nodes.length - 1 ? 0 : 12,
            ),
            child: NodeListItem(node: nodes[index]),
          );
        },
      ),
    );
  }
}
