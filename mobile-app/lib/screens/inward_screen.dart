import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/erp_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/erp_provider.dart';
import '../providers/godown_provider.dart';
import '../widgets/erp_widgets.dart';
import '../widgets/state_views.dart';

class InwardScreen extends StatefulWidget {
  const InwardScreen({super.key});

  @override
  State<InwardScreen> createState() => _InwardScreenState();
}

class _InwardScreenState extends State<InwardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GodownProvider>().loadGodowns();
      context.read<ErpProvider>().loadInward();
    });
  }

  Future<void> _openCreateModal() async {
    final godowns = context.read<GodownProvider>().godowns;
    if (godowns.isEmpty) {
      showAppMessage(context, 'Create a godown first before recording stock inward.');
      return;
    }

    final supplier = TextEditingController();
    final product = TextEditingController();
    final qty = TextEditingController();
    final unit = TextEditingController(text: 'bags');
    final cost = TextEditingController();
    final vehicle = TextEditingController();
    String selectedGodown = godowns.first.id;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('New Stock Inward'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: supplier, decoration: const InputDecoration(labelText: 'Supplier Name')),
                const SizedBox(height: 10),
                TextField(controller: product, decoration: const InputDecoration(labelText: 'Product')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: qty,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Quantity'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(controller: unit, decoration: const InputDecoration(labelText: 'Unit')),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selectedGodown,
                  decoration: const InputDecoration(labelText: 'Assign Godown'),
                  items: godowns
                      .map((g) => DropdownMenuItem(value: g.id, child: Text(g.name)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedGodown = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: cost,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Unit Cost ₹ (optional)'),
                ),
                const SizedBox(height: 10),
                TextField(controller: vehicle, decoration: const InputDecoration(labelText: 'Vehicle No. (optional)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Record & QR'),
            ),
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
    final entry = await erp.createInward(
      supplier: supplier.text.trim(),
      product: product.text.trim(),
      quantity: numQty,
      unit: unit.text.trim().isEmpty ? 'bags' : unit.text.trim(),
      godownId: selectedGodown,
      vehicle: vehicle.text.trim(),
      unitCost: double.tryParse(cost.text.trim()) ?? 0,
    );
    if (!mounted) return;
    if (entry != null) {
      await showDialog(
        context: context,
        builder: (_) => ErpQrDialog(
          title: 'Stock Inward Recorded',
          description: '${formatQty(entry.quantity)} ${entry.unit} of ${entry.product} added to ${entry.godownName}.',
          code: entry.code,
        ),
      );
    } else {
      showAppMessage(context, erp.errorMessage ?? 'Could not record inward.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final erp = context.watch<ErpProvider>();

    return Scaffold(
      drawer: const ErpDrawer(currentRoute: '/inward'),
      appBar: AppBar(title: const Text('Stock Inward')),
      floatingActionButton: auth.canEditStock
          ? FloatingActionButton.extended(
              onPressed: _openCreateModal,
              icon: const Icon(Icons.add),
              label: const Text('Inward Entry'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => context.read<ErpProvider>().loadInward(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (erp.isLoading && erp.inwardEntries.isEmpty)
              const LoadingView(message: 'Loading inward entries…')
            else if (erp.inwardEntries.isEmpty)
              EmptyView(
                message: 'No stock inward entries yet.',
                actionLabel: auth.canEditStock ? 'New Inward' : null,
                onAction: auth.canEditStock ? _openCreateModal : null,
              )
            else
              for (final e in erp.inwardEntries)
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
                                child: Text(e.code,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text('${e.product} · ${formatQty(e.quantity)} ${e.unit}',
                                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                              ),
                              StatusTag(e.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text('Supplier: ${e.supplier}', style: const TextStyle(fontSize: 12.5, color: ErpColors.text2)),
                          Text(
                            '${e.godownName}'
                            '${e.vehicle.isNotEmpty ? ' · ${e.vehicle}' : ''}'
                            '${e.totalValue > 0 ? ' · ${formatInr(e.totalValue)}' : ''}',
                            style: const TextStyle(fontSize: 12, color: ErpColors.text3),
                          ),
                          if (e.status == 'pending' && auth.canEditStock) ...[
                            const SizedBox(height: 8),
                            FilledButton.tonalIcon(
                              onPressed: () => erp.receiveInward(e.id),
                              icon: const Icon(Icons.check, size: 17),
                              label: const Text('Mark Received & Add Stock'),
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
