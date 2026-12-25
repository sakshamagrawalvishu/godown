import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/erp_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/erp_provider.dart';
import '../providers/godown_provider.dart';
import '../widgets/erp_widgets.dart';
import '../widgets/state_views.dart';

class TransfersScreen extends StatefulWidget {
  const TransfersScreen({super.key});

  @override
  State<TransfersScreen> createState() => _TransfersScreenState();
}

class _TransfersScreenState extends State<TransfersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GodownProvider>().loadGodowns();
      context.read<ErpProvider>().loadTransfers();
    });
  }

  Future<void> _openCreateTransfer() async {
    final godowns = context.read<GodownProvider>().godowns;
    if (godowns.length < 2) {
      showAppMessage(context, 'Create at least 2 godowns to transfer stock between them.');
      return;
    }

    String fromId = godowns[0].id;
    String toId = godowns[1].id;
    final product = TextEditingController();
    final qty = TextEditingController();
    final unit = TextEditingController(text: 'bags');
    final driver = TextEditingController();
    final vehicle = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Inter-Godown Transfer'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: fromId,
                  decoration: const InputDecoration(labelText: 'From Godown'),
                  items: godowns
                      .map((g) => DropdownMenuItem(value: g.id, child: Text(g.name)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => fromId = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: toId,
                  decoration: const InputDecoration(labelText: 'To Godown'),
                  items: godowns
                      .map((g) => DropdownMenuItem(value: g.id, child: Text(g.name)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => toId = v);
                  },
                ),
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
                TextField(controller: driver, decoration: const InputDecoration(labelText: 'Driver Name')),
                const SizedBox(height: 10),
                TextField(controller: vehicle, decoration: const InputDecoration(labelText: 'Vehicle No.')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Initiate')),
          ],
        ),
      ),
    );
    if (saved != true || !mounted) return;
    final numQty = double.tryParse(qty.text.trim()) ?? 0;
    if (fromId == toId) {
      showAppMessage(context, 'Source and destination godown must be different.');
      return;
    }
    if (product.text.trim().isEmpty || numQty <= 0) {
      showAppMessage(context, 'Enter product and positive quantity.');
      return;
    }

    final erp = context.read<ErpProvider>();
    final t = await erp.createTransfer(
      fromGodownId: fromId,
      toGodownId: toId,
      product: product.text.trim(),
      quantity: numQty,
      unit: unit.text.trim().isEmpty ? 'units' : unit.text.trim(),
      driver: driver.text.trim(),
      vehicle: vehicle.text.trim(),
    );
    if (!mounted) return;
    showAppMessage(
      context,
      t != null ? 'Transfer ${t.code} started.' : (erp.errorMessage ?? 'Transfer failed.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final erp = context.watch<ErpProvider>();

    return Scaffold(
      drawer: const ErpDrawer(currentRoute: '/transfers'),
      appBar: AppBar(title: const Text('Inter-Godown Transfer')),
      floatingActionButton: auth.canEditStock
          ? FloatingActionButton.extended(
              onPressed: _openCreateTransfer,
              icon: const Icon(Icons.swap_horiz),
              label: const Text('New Transfer'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => context.read<ErpProvider>().loadTransfers(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (erp.isLoading && erp.transfers.isEmpty)
              const LoadingView(message: 'Loading transfers…')
            else if (erp.transfers.isEmpty)
              EmptyView(
                message: 'No inter-godown transfers yet.',
                actionLabel: auth.canEditStock ? 'Start Transfer' : null,
                onAction: auth.canEditStock ? _openCreateTransfer : null,
              )
            else
              for (final t in erp.transfers)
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
                                child: Text(t.code,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text('${t.product} · ${formatQty(t.quantity)} ${t.unit}',
                                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                              ),
                              StatusTag(t.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text(t.fromGodownName,
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 6),
                                child: Icon(Icons.arrow_forward, size: 15, color: ErpColors.accent),
                              ),
                              Text(t.toGodownName,
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                            ],
                          ),
                          if (t.driver.isNotEmpty || t.vehicle.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text('${t.driver}${t.vehicle.isNotEmpty ? ' · ${t.vehicle}' : ''}',
                                  style: const TextStyle(fontSize: 12, color: ErpColors.text3)),
                            ),
                          if (t.status == 'in-transit' && auth.canEditStock) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                FilledButton.tonalIcon(
                                  onPressed: () => erp.receiveTransfer(t.id),
                                  icon: const Icon(Icons.check, size: 17),
                                  label: const Text('Confirm Received'),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: () => erp.cancelTransfer(t.id),
                                  child: const Text('Cancel', style: TextStyle(color: ErpColors.red)),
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
