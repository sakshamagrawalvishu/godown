import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/erp_theme.dart';
import '../models/inventory_item.dart';
import '../providers/auth_provider.dart';
import '../providers/godown_provider.dart';
import '../providers/inventory_provider.dart';
import '../utils/inventory_utils.dart';
import '../widgets/erp_widgets.dart';
import '../widgets/state_views.dart';

/// Godown detail screen with real-time quick `+` / `-` stock adjustments,
/// low-stock / dead-inventory badges, and item CRUD.
class GodownDetailScreen extends StatefulWidget {
  final String godownId;
  const GodownDetailScreen({super.key, required this.godownId});

  @override
  State<GodownDetailScreen> createState() => _GodownDetailScreenState();
}

class _GodownDetailScreenState extends State<GodownDetailScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _search.addListener(() {
      if (_query != _search.text) setState(() => _query = _search.text);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GodownProvider>().loadDetail(widget.godownId);
      context.read<InventoryProvider>().loadItems(widget.godownId);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _adjustQuick(InventoryItem item, double delta) async {
    final provider = context.read<InventoryProvider>();
    final ok = await provider.adjust(item.id, delta: delta);
    if (!mounted) return;
    if (!ok) showAppMessage(context, provider.errorMessage ?? 'Adjustment failed.');
  }

  Future<void> _showAdjustDialog(InventoryItem item) async {
    final ctrl = TextEditingController(text: '10');
    final reasonCtrl = TextEditingController();
    final isAdd = ValueNotifier<bool>(true);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Adjust ${item.itemName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Current: ${formatQty(item.quantity)} ${item.unit}',
                style: const TextStyle(color: ErpColors.text2)),
            const SizedBox(height: 12),
            ValueListenableBuilder<bool>(
              valueListenable: isAdd,
              builder: (_, adding, _) => Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('+ Add Stock'),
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
            const SizedBox(height: 10),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'Reason (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Apply')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final val = double.tryParse(ctrl.text.trim()) ?? 0;
    if (val <= 0) {
      showAppMessage(context, 'Enter a positive number.');
      return;
    }
    final delta = isAdd.value ? val : -val;
    final provider = context.read<InventoryProvider>();
    final success = await provider.adjust(item.id, delta: delta, reason: reasonCtrl.text.trim());
    if (!mounted) return;
    showAppMessage(
      context,
      success ? 'Stock updated.' : (provider.errorMessage ?? 'Adjustment failed.'),
    );
  }

  Future<void> _confirmDeleteInventory(String id, String name) async {
    final provider = context.read<InventoryProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete item?'),
        content: Text('Delete "$name" from this godown?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: ErpColors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final ok = await provider.remove(id);
    if (!mounted) return;
    showAppMessage(context, ok ? 'Item deleted.' : (provider.errorMessage ?? 'Delete failed.'));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final godowns = context.watch<GodownProvider>();
    final inventory = context.watch<InventoryProvider>();
    final godown = godowns.selected?.id == widget.godownId ? godowns.selected : null;
    final visibleItems = filterInventoryByName(inventory.items, _query);

    return Scaffold(
      appBar: AppBar(
        title: Text(godown?.name ?? 'Godown Details'),
        actions: [
          if (auth.canManage && godown != null)
            IconButton(
              tooltip: 'Edit godown',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/godowns/${widget.godownId}/edit'),
            ),
        ],
      ),
      floatingActionButton: auth.canEditStock
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/godowns/${widget.godownId}/inventory/new'),
              icon: const Icon(Icons.add),
              label: const Text('Add Item'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async {
          final gp = context.read<GodownProvider>();
          final ip = context.read<InventoryProvider>();
          await gp.loadDetail(widget.godownId);
          await ip.loadItems(widget.godownId);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (godown != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(godown.name,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      Text(godown.location,
                          style: const TextStyle(color: ErpColors.text2, fontSize: 13)),
                      const SizedBox(height: 12),
                      CapacityBar(
                        name: '${inventory.items.length} items · Value ${formatInr(godown.stockValue)}',
                        percent: godown.utilizationPercent,
                        rightLabel: '${godown.utilizationPercent}% of ${formatQty(godown.capacity)}',
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 14),
            TextField(
              controller: _search,
              decoration: InputDecoration(
                labelText: 'Search stock items',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => _search.clear(),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            if (inventory.isLoading && inventory.items.isEmpty)
              const LoadingView(message: 'Loading inventory…')
            else if (visibleItems.isEmpty)
              EmptyView(
                message: 'No stock items found in this godown.',
                actionLabel: auth.canEditStock ? 'Add Item' : null,
                onAction: auth.canEditStock
                    ? () => context.push('/godowns/${widget.godownId}/inventory/new')
                    : null,
              )
            else
              for (final item in visibleItems)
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
                                    style: const TextStyle(
                                        fontSize: 15, fontWeight: FontWeight.w700)),
                              ),
                              if (item.isLowStock) const StatusTag('LOW', color: ErpColors.red),
                              if (item.isDeadStock) ...[
                                const SizedBox(width: 6),
                                const StatusTag('DEAD', color: ErpColors.amber),
                              ],
                              if (!item.isLowStock && !item.isDeadStock)
                                const StatusTag('OK', color: ErpColors.green),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${formatQty(item.quantity)} ${item.unit}'
                            '${item.unitPrice > 0 ? '  ·  ${formatInr(item.stockValue)}' : ''}'
                            '${item.minStock > 0 ? '  ·  Min: ${formatQty(item.minStock)}' : ''}',
                            style: const TextStyle(color: ErpColors.text2, fontSize: 12.5),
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
                                  onPressed: () => _adjustQuick(item, -1),
                                  child: const Icon(Icons.remove, size: 18, color: ErpColors.red),
                                ),
                                const SizedBox(width: 6),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(42, 34),
                                    padding: EdgeInsets.zero,
                                  ),
                                  onPressed: () => _adjustQuick(item, 1),
                                  child: const Icon(Icons.add, size: 18, color: ErpColors.green),
                                ),
                                const SizedBox(width: 6),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  ),
                                  onPressed: () => _showAdjustDialog(item),
                                  child: const Text('+/− Qty', style: TextStyle(fontSize: 12)),
                                ),
                                const Spacer(),
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, size: 19),
                                  onPressed: () => context.push(
                                    '/godowns/${widget.godownId}/inventory/${item.id}/edit',
                                    extra: item,
                                  ),
                                ),
                                if (auth.canManage)
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        size: 19, color: ErpColors.red),
                                    onPressed: () => _confirmDeleteInventory(item.id, item.itemName),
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
