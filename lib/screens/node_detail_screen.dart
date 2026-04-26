import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/node_history_model.dart';
import '../models/node_model.dart';
import '../providers/node_provider.dart';
import '../widgets/status_badge.dart';

class NodeDetailScreen extends StatefulWidget {
  const NodeDetailScreen({required this.node, super.key});

  final NodeModel node;

  @override
  State<NodeDetailScreen> createState() => _NodeDetailScreenState();
}

class _NodeDetailScreenState extends State<NodeDetailScreen> {
  @override
  void initState() {
    super.initState();
    context.read<NodeProvider>().fetchHistory(widget.node.id);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NodeProvider>();
    final isCurrentHistory = provider.historyNodeId == widget.node.id;
    final historyState = isCurrentHistory
        ? provider.historyState
        : NodeLoadState.loading;
    final history = isCurrentHistory ? provider.history : const <NodeHistory>[];
    final historyError = isCurrentHistory ? provider.historyError : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Node')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _displayValue(widget.node.name),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),
              StatusBadge(status: widget.node.status),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _DetailRow(
                        label: 'IP Address',
                        value: _displayValue(widget.node.ipAddress),
                        icon: Icons.lan_outlined,
                      ),
                      const Divider(height: 24),
                      _DetailRow(
                        label: 'Status',
                        value: widget.node.status.label,
                        icon: Icons.monitor_heart_outlined,
                      ),
                      const Divider(height: 24),
                      _DetailRow(
                        label: 'Created At',
                        value: _formatDateTime(widget.node.createdAt),
                        icon: Icons.calendar_today_outlined,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Riwayat Status',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              _HistorySection(
                state: historyState,
                history: history,
                errorMessage: historyError,
                formatDateTime: _formatDateTime,
                onRetry: _retryHistory,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDateTime(DateTime? value) {
    if (value == null) {
      return 'Tidak tersedia';
    }

    return DateFormat('dd MMM yyyy, HH:mm').format(value.toLocal());
  }

  Future<void> _retryHistory() {
    return context.read<NodeProvider>().fetchHistory(widget.node.id);
  }
}

class _HistorySection extends StatelessWidget {
  const _HistorySection({
    required this.state,
    required this.history,
    required this.errorMessage,
    required this.formatDateTime,
    required this.onRetry,
  });

  final NodeLoadState state;
  final List<NodeHistory> history;
  final String? errorMessage;
  final String Function(DateTime? value) formatDateTime;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    if (state == NodeLoadState.initial || state == NodeLoadState.loading) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Memuat riwayat...'),
              ],
            ),
          ),
        ),
      );
    }

    if (state == NodeLoadState.error) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(errorMessage ?? 'Gagal memuat riwayat'),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (history.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.history_toggle_off_outlined, color: Color(0xFF64748B)),
              SizedBox(width: 10),
              Text('Belum ada riwayat'),
            ],
          ),
        ),
      );
    }

    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: history.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final item = history[index];

          return ListTile(
            leading: Icon(
              statusIcon(item.status),
              color: statusColor(item.status),
            ),
            title: Text(
              item.status.label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(formatDateTime(item.timestamp)),
          );
        },
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: const Color(0xFF64748B)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF64748B),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

String _displayValue(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Tidak tersedia';
  }

  return value.trim();
}
