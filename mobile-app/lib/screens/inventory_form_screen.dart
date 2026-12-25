import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/inventory_item.dart';
import '../providers/auth_provider.dart';
import '../providers/godown_provider.dart';
import '../providers/inventory_provider.dart';
import '../utils/inventory_utils.dart';
import '../widgets/state_views.dart';

class InventoryFormScreen extends StatefulWidget {
  final String godownId;
  final InventoryItem? existing;
  const InventoryFormScreen({super.key, required this.godownId, this.existing});

  bool get isEdit => existing != null;

  @override
  State<InventoryFormScreen> createState() => _InventoryFormScreenState();
}

class _InventoryFormScreenState extends State<InventoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _quantity;
  late final TextEditingController _unit;
  late final TextEditingController _minStock;
  late final TextEditingController _unitPrice;
  late final TextEditingController _costPrice;
  String? _selectedGodownId;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.itemName ?? '');
    _quantity = TextEditingController(text: e == null ? '' : formatQuantity(e.quantity));
    _unit = TextEditingController(text: e?.unit ?? 'bags');
    _minStock = TextEditingController(text: e == null || e.minStock == 0 ? '' : formatQuantity(e.minStock));
    _unitPrice = TextEditingController(text: e == null || e.unitPrice == 0 ? '' : formatQuantity(e.unitPrice));
    _costPrice = TextEditingController(text: e == null || e.costPrice == 0 ? '' : formatQuantity(e.costPrice));
    _selectedGodownId = e?.godownId ?? widget.godownId;
    if (widget.isEdit) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final g = context.read<GodownProvider>();
        if (g.godowns.isEmpty && !g.isLoading) g.loadGodowns();
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _unit.dispose();
    _minStock.dispose();
    _unitPrice.dispose();
    _costPrice.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<InventoryProvider>();
    final qty = clampQuantity(double.parse(_quantity.text.trim()));
    final minStock = double.tryParse(_minStock.text.trim()) ?? 0;
    final unitPrice = double.tryParse(_unitPrice.text.trim()) ?? 0;
    final costPrice = double.tryParse(_costPrice.text.trim()) ?? 0;

    final bool ok;
    if (widget.isEdit) {
      final original = widget.existing!.godownId;
      ok = await provider.update(
        widget.existing!.id,
        itemName: _name.text.trim(),
        quantity: qty,
        unit: _unit.text.trim(),
        minStock: minStock,
        unitPrice: unitPrice,
        costPrice: costPrice,
        godownId: (_selectedGodownId != null && _selectedGodownId != original)
            ? _selectedGodownId
            : null,
      );
    } else {
      ok = await provider.create(
        itemName: _name.text.trim(),
        quantity: qty,
        unit: _unit.text.trim(),
        minStock: minStock,
        unitPrice: unitPrice,
        costPrice: costPrice,
        godownId: widget.godownId,
      );
    }
    if (!mounted) return;
    if (ok) {
      showAppMessage(context, widget.isEdit ? 'Item updated.' : 'Item added.');
      context.pop();
    } else {
      showAppMessage(context, provider.errorMessage ?? 'Save failed.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InventoryProvider>();
    final canManage = context.watch<AuthProvider>().canManage;
    final godowns = context.watch<GodownProvider>().godowns;

    return Scaffold(
      appBar: AppBar(title: Text(widget.isEdit ? 'Edit Stock Item' : 'Add Stock Item')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Item / Product Name'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter an item name.' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _quantity,
                      decoration: const InputDecoration(labelText: 'Quantity'),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) {
                        final n = double.tryParse((v ?? '').trim());
                        return (n == null || n < 0) ? 'Enter ≥ 0' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _unit,
                      decoration: const InputDecoration(labelText: 'Unit (bags, tons, pcs)'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter unit' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _minStock,
                decoration: const InputDecoration(
                  labelText: 'Min Stock Alert Level (optional)',
                  hintText: 'Alert when qty drops to or below this',
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _unitPrice,
                      decoration: const InputDecoration(labelText: 'Selling Price / unit (₹)'),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _costPrice,
                      decoration: const InputDecoration(labelText: 'Cost Price / unit (₹)'),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                ],
              ),
              if (widget.isEdit && canManage && godowns.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: godowns.any((g) => g.id == _selectedGodownId)
                      ? _selectedGodownId
                      : null,
                  decoration: const InputDecoration(labelText: 'Godown'),
                  items: godowns
                      .map((g) => DropdownMenuItem(value: g.id, child: Text(g.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedGodownId = v),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: provider.isSaving ? null : _submit,
                child: provider.isSaving
                    ? const SizedBox(
                        height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(widget.isEdit ? 'Save Changes' : 'Add Stock Item'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
