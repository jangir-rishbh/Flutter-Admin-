import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import 'product_form_state.dart';

class AddBrandDialog extends StatefulWidget {
  const AddBrandDialog({super.key});

  @override
  State<AddBrandDialog> createState() => _AddBrandDialogState();
}

class _AddBrandDialogState extends State<AddBrandDialog> {
  final _nameCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      showAppToast(context, 'Enter a brand name', isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final res = await ApiClient.instance.dio.post(
        '/admin/brands',
        data: {
          'name': name,
          'slug': productSlugify(name),
          'isActive': true,
        },
      );
      final json = ApiClient.unwrapMap(res);
      if (mounted) {
        final created = json['data'] is Map
            ? Map<String, dynamic>.from(json['data'] as Map)
            : <String, dynamic>{'name': name};
        Navigator.pop(context, created);
      }
    } catch (e) {
      if (mounted) {
        showAppToast(context, 'Failed to create brand: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add New Brand'),
      content: SizedBox(
        width: 380,
        child: TextField(
          controller: _nameCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Brand Name *',
            hintText: 'e.g. Ma Baba Signature',
          ),
          onSubmitted: (_) => _saving ? null : _submit(),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Adding...' : 'Create Brand'),
        ),
      ],
    );
  }
}
