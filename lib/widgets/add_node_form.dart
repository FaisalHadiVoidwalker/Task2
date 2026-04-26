import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/node_model.dart';
import '../providers/node_provider.dart';
import 'status_badge.dart';

class AddNodeForm extends StatefulWidget {
  const AddNodeForm({super.key});

  @override
  State<AddNodeForm> createState() => _AddNodeFormState();
}

class _AddNodeFormState extends State<AddNodeForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ipController = TextEditingController();
  final _ipFocusNode = FocusNode();
  NodeStatus _status = NodeStatus.normal;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _ipController.dispose();
    _ipFocusNode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) {
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final provider = context.read<NodeProvider>();
    final success = await provider.addNode(
      name: _nameController.text.trim(),
      ipAddress: _ipController.text.trim(),
      status: _status,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      _nameController.clear();
      _ipController.clear();
      Navigator.of(context).pop(true);
      return;
    }

    final message = provider.errorMessage ?? 'Gagal menambahkan node';
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    setState(() {
      _isSubmitting = false;
      _errorMessage = message;
    });
  }

  void _revalidateForm(String _) {
    if (_errorMessage != null) {
      setState(() {
        _errorMessage = null;
      });
    }

    final formState = _formKey.currentState;
    if (formState != null) {
      formState.validate();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.add_circle_outline),
      title: const Text('Tambah Node'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                enabled: !_isSubmitting,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nama node',
                  prefixIcon: Icon(Icons.devices_other_outlined),
                ),
                onChanged: _revalidateForm,
                onFieldSubmitted: (_) {
                  _ipFocusNode.requestFocus();
                },
                validator: _validateName,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ipController,
                focusNode: _ipFocusNode,
                enabled: !_isSubmitting,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'IP address',
                  prefixIcon: Icon(Icons.lan_outlined),
                ),
                onChanged: _revalidateForm,
                onFieldSubmitted: (_) {
                  _submit();
                },
                validator: _validateIpAddress,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<NodeStatus>(
                initialValue: _status,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  prefixIcon: Icon(Icons.monitor_heart_outlined),
                ),
                items: NodeStatus.values.map((status) {
                  return DropdownMenuItem<NodeStatus>(
                    value: status,
                    child: StatusBadge(status: status, compact: true),
                  );
                }).toList(),
                onChanged: _isSubmitting
                    ? null
                    : (status) {
                        if (status == null) {
                          return;
                        }

                        setState(() {
                          _status = status;
                        });
                      },
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nama node wajib diisi';
    }

    return null;
  }

  String? _validateIpAddress(String? value) {
    final ipAddress = value?.trim() ?? '';
    final parts = ipAddress.split('.');
    final isValid =
        parts.length == 4 &&
        parts.every((part) {
          final number = int.tryParse(part);

          return RegExp(r'^\d{1,3}$').hasMatch(part) &&
              number != null &&
              number >= 0 &&
              number <= 255;
        });

    if (ipAddress.isEmpty || !isValid) {
      return 'Format IP tidak valid';
    }

    return null;
  }
}
