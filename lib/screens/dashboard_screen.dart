import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/node_model.dart';
import '../providers/auth_provider.dart';
import '../providers/node_provider.dart';
import 'node_detail_screen.dart';
import '../widgets/add_node_form.dart';
import '../widgets/node_card.dart';
import '../widgets/status_badge.dart';
import '../widgets/status_summary_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isInitialLoad = true;
  bool _isRetrying = false;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      if (!mounted) {
        return;
      }

      await context.read<NodeProvider>().fetchNodes();

      if (!mounted) {
        return;
      }

      setState(() {
        _isInitialLoad = false;
      });

      _startPolling();
    });
  }

  Future<void> _refreshNodes() {
    return context.read<NodeProvider>().fetchNodes(showLoading: false);
  }

  Future<void> _retryNodes() async {
    if (_isRetrying) {
      return;
    }

    setState(() {
      _isRetrying = true;
    });

    await context.read<NodeProvider>().fetchNodes(showLoading: false);

    if (!mounted) {
      return;
    }

    setState(() {
      _isRetrying = false;
    });
  }

  Future<void> _logout() async {
    context.read<NodeProvider>().reset();
    await context.read<AuthProvider>().logout();
  }

  Future<void> _showAddNodeDialog() async {
    final added = await showDialog<bool>(
      context: context,
      builder: (_) => const AddNodeForm(),
    );

    if (added == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Node berhasil ditambahkan')),
      );
    }
  }

  Future<void> _updateStatus(NodeModel node, NodeStatus status) async {
    final provider = context.read<NodeProvider>();
    final success = await provider.updateStatus(id: node.id, status: status);

    if (!mounted) {
      return;
    }

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status berhasil diperbarui')),
      );
      return;
    }

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Gagal mengubah status node.'),
        ),
      );
    }
  }

  void _startPolling() {
    if (_pollingTimer?.isActive ?? false) {
      return;
    }

    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) {
        return;
      }

      final provider = context.read<NodeProvider>();
      if (provider.isBusy) {
        return;
      }

      provider.fetchNodes(showLoading: false);
    });
  }

  void _openNodeDetail(NodeModel node) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => NodeDetailScreen(node: node)));
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NodeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Node Monitor'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed:
                _isInitialLoad ||
                    provider.state == NodeLoadState.loading ||
                    provider.isBusy
                ? null
                : _refreshNodes,
            icon: provider.isFetching
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isInitialLoad || provider.isBusy
            ? null
            : _showAddNodeDialog,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Node'),
      ),
      body: _isInitialLoad
          ? const _DashboardLoadingState()
          : switch (provider.state) {
              NodeLoadState.initial => const _DashboardLoadingState(),
              NodeLoadState.loading =>
                _isRetrying
                    ? _DashboardErrorState(
                        message:
                            provider.errorMessage ??
                            'Gagal mengambil data nodes.',
                        onRetry: _retryNodes,
                        isRetrying: true,
                      )
                    : const _DashboardLoadingState(),
              NodeLoadState.error => _DashboardErrorState(
                message: provider.errorMessage ?? 'Gagal mengambil data nodes.',
                onRetry: _retryNodes,
                isRetrying: _isRetrying || provider.isBusy,
              ),
              NodeLoadState.loaded =>
                provider.nodes.isEmpty
                    ? const _DashboardEmptyState()
                    : _DashboardContent(
                        provider: provider,
                        onRefresh: _refreshNodes,
                        onStatusChanged: _updateStatus,
                        onNodeTap: _openNodeDetail,
                      ),
            },
    );
  }
}

class _DashboardLoadingState extends StatelessWidget {
  const _DashboardLoadingState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 12),
          Text(
            'Memuat data...',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF64748B),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardEmptyState extends StatelessWidget {
  const _DashboardEmptyState();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.devices_other_outlined,
                size: 52,
                color: Color(0xFF64748B),
              ),
              const SizedBox(height: 14),
              Text(
                'Belum ada node',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tambahkan node untuk mulai monitoring',
                style: textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF64748B),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardErrorState extends StatelessWidget {
  const _DashboardErrorState({
    required this.message,
    required this.onRetry,
    required this.isRetrying,
  });

  final String message;
  final Future<void> Function() onRetry;
  final bool isRetrying;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Color(0xFFDC2626)),
            const SizedBox(height: 12),
            Text(
              'Gagal memuat data',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: isRetrying ? null : onRetry,
              child: isRetrying
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.provider,
    required this.onRefresh,
    required this.onStatusChanged,
    required this.onNodeTap,
  });

  final NodeProvider provider;
  final Future<void> Function() onRefresh;
  final Future<void> Function(NodeModel node, NodeStatus status)
  onStatusChanged;
  final ValueChanged<NodeModel> onNodeTap;

  @override
  Widget build(BuildContext context) {
    final filteredNodes = provider.filteredNodes;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: filteredNodes.isEmpty ? 4 : filteredNodes.length + 3,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return const _DashboardHeader();
          }

          if (index == 1) {
            return StatusSummaryCard(provider: provider);
          }

          if (index == 2) {
            return _FilterSection(provider: provider);
          }

          if (filteredNodes.isEmpty) {
            return const _FilteredEmptyState();
          }

          final node = filteredNodes[index - 3];

          return NodeCard(
            node: node,
            enabled: !provider.isBusy,
            isUpdating: provider.isUpdatingNode(node.id),
            onTap: () {
              onNodeTap(node);
            },
            onStatusChanged: (status) {
              onStatusChanged(node, status);
            },
          );
        },
      ),
    );
  }
}

class _FilterSection extends StatelessWidget {
  const _FilterSection({required this.provider});

  final NodeProvider provider;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Filter status',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  const [
                    ('all', 'Semua', null),
                    ('normal', 'Normal', NodeStatus.normal),
                    ('warning', 'Warning', NodeStatus.warning),
                    ('compromised', 'Compromised', NodeStatus.compromised),
                    ('offline', 'Offline', NodeStatus.offline),
                  ].map((filter) {
                    final status = filter.$3;
                    final selected = provider.filter == filter.$1;

                    return ChoiceChip(
                      backgroundColor: Colors.white,
                      selectedColor: const Color(0xFFDBEAFE),
                      side: BorderSide(
                        color: selected
                            ? const Color(0xFF2563EB)
                            : const Color(0xFFCBD5E1),
                      ),
                      avatar: status == null
                          ? Icon(
                              Icons.all_inclusive,
                              size: 18,
                              color: selected
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFF64748B),
                            )
                          : Icon(
                              statusIcon(status),
                              size: 18,
                              color: selected
                                  ? statusColor(status)
                                  : const Color(0xFF64748B),
                            ),
                      labelStyle: TextStyle(
                        color: selected
                            ? const Color(0xFF1E3A8A)
                            : const Color(0xFF334155),
                        fontWeight: FontWeight.w700,
                      ),
                      label: Text(filter.$2),
                      selected: selected,
                      onSelected: (_) {
                        provider.setFilter(filter.$1);
                      },
                    );
                  }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Monitoring Node',
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Pantau status node dan perubahan terbaru secara ringkas.',
            style: textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilteredEmptyState extends StatelessWidget {
  const _FilteredEmptyState();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            'Tidak ada node untuk filter ini',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
