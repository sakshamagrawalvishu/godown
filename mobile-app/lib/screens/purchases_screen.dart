import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/erp_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/erp_provider.dart';
import '../providers/godown_provider.dart';
import '../widgets/erp_widgets.dart';
import '../widgets/state_views.dart';

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GodownProvider>().loadGodowns();
      context.read<ErpProvider>().loadPurchases();
    });
  }

  Future<void> _openCreatePo() async {
    final godowns = context.read<GodownProvider>().godowns;
    final supplier = TextEditingController();
    final product = TextEditingController();
    final qty = TextEditingController();
    final unit = TextEditingController(text: 'bags');
    final value = TextEditingController();
    String selectedGodown = godowns.isNotEmpty ? godowns.first.id : '';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('New Purchase Request'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: supplier, decoration: const InputDecoration(labelText: 'Supplier')),
                const SizedBox(height: 10),
                TextField(controller: product, decoration: const InputDecoration(labelText: 'Product')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: qty,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Qty'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(controller: unit, decoration: const InputDecoration(labelText: 'Unit')),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: value,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Estimated Value (₹)'),
                ),
                if (godowns.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedGodown,
                    decoration: const InputDecoration(labelText: 'Target Godown'),
                    items: godowns
                        .map((g) => DropdownMenuItem(value: g.id, child: Text(g.name)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedGodown = v);
                    },
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Submit PO')),
          ],
        ),
      ),
    );
    if (saved != true || !mounted) return;
    final numQty = double.tryParse(qty.text.trim()) ?? 0;
    if (supplier.text.trim().isEmpty || product.text.trim().isEmpty || numQty <= 0) {
      showAppMessage(context, 'Enter supplier, product and positive quantity.');
      return;
    }

    final erp = context.read<ErpProvider>();
    final ok = await erp.createPurchase(
      supplier: supplier.text.trim(),
      product: product.text.trim(),
      quantity: numQty,
      unit: unit.text.trim().isEmpty ? 'bags' : unit.text.trim(),
      estimatedValue: double.tryParse(value.text.trim()) ?? 0,
      godownId: selectedGodown.isEmpty ? null : selectedGodown,
    );
    if (!mounted) return;
    showAppMessage(context, ok ? 'Purchase order submitted.' : (erp.errorMessage ?? 'Failed.'));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final erp = context.watch<ErpProvider>();

    return Scaffold(
      drawer: const ErpDrawer(currentRoute: '/purchases'),
      appBar: AppBar(title: const Text('Purchase Approval')),
      floatingActionButton: auth.canEditStock
          ? FloatingActionButton.extended(
              onPressed: _openCreatePo,
              icon: const Icon(Icons.add_shopping_cart),
              label: const Text('Request PO'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => context.read<ErpProvider>().loadPurchases(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (erp.isLoading && erp.purchases.isEmpty)
              const LoadingView(message: 'Loading purchase orders…')
            else if (erp.purchases.isEmpty)
              EmptyView(
                message: 'No purchase orders yet.',
                actionLabel: auth.canEditStock ? 'Request PO' : null,
                onAction: auth.canEditStock ? _openCreatePo : null,
              )
            else
              for (final po in erp.purchases)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: ErpColors.bg3,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(po.code,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text('${po.product} · ${formatQty(po.quantity)} ${po.unit}',
                                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                              ),
                              StatusTag(po.status),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Supplier: ${po.supplier}'
                            '${po.estimatedValue > 0 ? '  ·  ${formatInr(po.estimatedValue)}' : ''}',
                            style: const TextStyle(fontSize: 12.5, color: ErpColors.text2),
                          ),
                          Text(
                            '${po.godownName.isNotEmpty ? po.godownName : 'Unassigned'}'
                            '${po.requestedByName.isNotEmpty ? ' · By ${po.requestedByName}' : ''}',
                            style: const TextStyle(fontSize: 12, color: ErpColors.text3),
                          ),
                          if (po.status == 'pending' && auth.canManage) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                FilledButton.tonalIcon(
                                  onPressed: () => erp.approvePurchase(po.id, receiveNow: true),
                                  icon: const Icon(Icons.check, size: 17, color: ErpColors.green),
                                  label: const Text('Approve & Stock In'),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: () => erp.rejectPurchase(po.id),
                                  child: const Text('Reject', style: TextStyle(color: ErpColors.red)),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
