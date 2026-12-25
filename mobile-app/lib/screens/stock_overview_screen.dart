import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/erp_theme.dart';
import '../models/inventory_item.dart';
import '../providers/auth_provider.dart';
import '../providers/godown_provider.dart';
import '../providers/inventory_provider.dart';
import '../widgets/erp_widgets.dart';
import '../widgets/state_views.dart';

/// Multi-godown Stock Overview with inline `+` / `−` stock adjustments.
class StockOverviewScreen extends StatefulWidget {
  const StockOverviewScreen({super.key});

  @override
  State<StockOverviewScreen> createState() => _StockOverviewScreenState();
}

class _StockOverviewScreenState extends State<StockOverviewScreen> {
  String _search = '';
  String _godownFilter = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GodownProvider>().loadGodowns();
      context.read<InventoryProvider>().loadAllItems();
    });
  }

  Future<void> _adjust(InventoryItem item, double delta) async {
    final p = context.read<InventoryProvider>();
    final ok = await p.adjust(item.id, delta: delta);
    if (!mounted) return;
    if (!ok) showAppMessage(context, p.errorMessage ?? 'Could not adjust stock.');
  }

  Future<void> _showCustomAdjust(InventoryItem item) async {
    final ctrl = TextEditingController(text: '5');
    final isAdd = ValueNotifier<bool>(true);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${item.itemName} (${item.godownName ?? ''})'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Current stock: ${formatQty(item.quantity)} ${item.unit}',
                style: const TextStyle(color: ErpColors.text2)),
            const SizedBox(height: 12),
            ValueListenableBuilder<bool>(
              valueListenable: isAdd,
              builder: (_, adding, _) => Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('+ Add'),
                      selected: adding,
                      selectedColor: ErpColors.tint(ErpColors.green, 0.25),
                      onSelected: (_) => isAdd.value = true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('− Subtract'),
                      selected: !adding,
                      selectedColor: ErpColors.tint(ErpColors.red, 0.25),
                      onSelected: (_) => isAdd.value = false,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Quantity (${item.unit})'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Update')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final val = double.tryParse(ctrl.text.trim()) ?? 0;
    if (val <= 0) return;
    await _adjust(item, isAdd.value ? val : -val);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final godowns = context.watch<GodownProvider>().godowns;
    final inv = context.watch<InventoryProvider>();

    final filtered = inv.items.where((i) {
      if (_godownFilter.isNotEmpty && i.godownId != _godownFilter) return false;
      if (_search.isNotEmpty && !i.itemName.toLowerCase().contains(_search.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      drawer: const ErpDrawer(currentRoute: '/stock'),
      appBar: AppBar(
        title: const Text('Stock Overview'),
        actions: [
          if (auth.canEditStock)
            IconButton(
              tooltip: 'Inward',
              icon: const Icon(Icons.move_to_inbox_outlined),
              onPressed: () => context.go('/inward'),
            ),
          if (auth.canEditStock)
            IconButton(
              tooltip: 'Transfer',
              icon: const Icon(Icons.swap_horiz),
              onPressed: () => context.go('/transfers'),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          final gp = context.read<GodownProvider>();
          final ip = context.read<InventoryProvider>();
          await gp.loadGodowns();
          await ip.loadAllItems();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search product...',
                      prefixIcon: Icon(Icons.search, size: 19),
                    ),
                    onChanged: (v) => setState(() => _search = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _godownFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('All', overflow: TextOverflow.ellipsis)),
                      ...godowns.map((g) => DropdownMenuItem(
                            value: g.id,
                            child: Text(g.name, overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (v) => setState(() => _godownFilter = v ?? ''),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (inv.isLoading && inv.items.isEmpty)
              const LoadingView(message: 'Loading stock across godowns…')
            else if (filtered.isEmpty)
              EmptyView(
                message: 'No stock items yet. Add a godown and record stock inward or add items directly.',
                actionLabel: 'Go to Godowns',
                onAction: () => context.go('/godowns'),
              )
            else
              for (final item in filtered)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(item.itemName,
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                              ),
                              if (item.isLowStock) const StatusTag('LOW', color: ErpColors.red),
                              if (item.isDeadStock) ...[
                                const SizedBox(width: 4),
                                const StatusTag('DEAD', color: ErpColors.amber),
                              ],
                              if (!item.isLowStock && !item.isDeadStock)
                                const StatusTag('OK', color: ErpColors.green),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${item.godownName ?? 'Godown'}  ·  ${formatQty(item.quantity)} ${item.unit}'
                            '${item.unitPrice > 0 ? '  ·  ${formatInr(item.stockValue)}' : ''}',
                            style: const TextStyle(fontSize: 12.5, color: ErpColors.text2),
                          ),
                          if (auth.canEditStock) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(42, 34),
                                    padding: EdgeInsets.zero,
                                  ),
                                  onPressed: () => _adjust(item, -1),
                                  child: const Icon(Icons.remove, size: 18, color: ErpColors.red),
                                ),
                                const SizedBox(width: 6),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(42, 34),
                                    padding: EdgeInsets.zero,
                                  ),
                                  onPressed: () => _adjust(item, 1),
                                  child: const Icon(Icons.add, size: 18, color: ErpColors.green),
                                ),
                                const SizedBox(width: 6),
                                OutlinedButton(
                                  onPressed: () => _showCustomAdjust(item),
                                  child: const Text('+/− Custom', style: TextStyle(fontSize: 12)),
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
