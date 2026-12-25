import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/erp_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/erp_provider.dart';
import '../providers/godown_provider.dart';
import '../widgets/erp_widgets.dart';
import '../widgets/state_views.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GodownProvider>().loadGodowns();
      context.read<ErpProvider>().loadOrders();
    });
  }

  Future<void> _openCreateOrder() async {
    final godowns = context.read<GodownProvider>().godowns;
    final customer = TextEditingController();
    final phone = TextEditingController();
    final address = TextEditingController();
    final product = TextEditingController();
    final qty = TextEditingController();
    final unit = TextEditingController(text: 'bags');
    final price = TextEditingController();
    final slot = TextEditingController(text: '9:00–11:00 AM');
    String selectedGodown = ''; // empty -> auto-assign godown with stock!

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Create Sales Order'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: customer, decoration: const InputDecoration(labelText: 'Customer Name')),
                const SizedBox(height: 10),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone (optional)'),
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
                DropdownButtonFormField<String>(
                  initialValue: selectedGodown,
                  decoration: const InputDecoration(labelText: 'Godown (Auto-assign supported)'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Auto-assign with stock')),
                    ...godowns.map((g) => DropdownMenuItem(value: g.id, child: Text(g.name))),
                  ],
                  onChanged: (v) => setModalState(() => selectedGodown = v ?? ''),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: price,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Unit Price ₹ (optional)'),
                ),
                const SizedBox(height: 10),
                TextField(controller: address, decoration: const InputDecoration(labelText: 'Delivery Address')),
                const SizedBox(height: 10),
                TextField(controller: slot, decoration: const InputDecoration(labelText: 'Time Slot')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Create Order')),
          ],
        ),
      ),
    );
    if (saved != true || !mounted) return;
    final numQty = double.tryParse(qty.text.trim()) ?? 0;
    if (customer.text.trim().isEmpty || product.text.trim().isEmpty || numQty <= 0) {
      showAppMessage(context, 'Enter customer, product and positive quantity.');
      return;
    }

    final erp = context.read<ErpProvider>();
    final order = await erp.createOrder(
      customer: customer.text.trim(),
      customerPhone: phone.text.trim(),
      deliveryAddress: address.text.trim(),
      product: product.text.trim(),
      quantity: numQty,
      unit: unit.text.trim().isEmpty ? 'units' : unit.text.trim(),
      unitPrice: double.tryParse(price.text.trim()),
      godownId: selectedGodown.isEmpty ? null : selectedGodown,
      timeSlot: slot.text.trim(),
    );
    if (!mounted) return;
    if (order != null) {
      await showDialog(
        context: context,
        builder: (_) => ErpQrDialog(
          title: 'Order Created & Stock Deducted',
          description: 'Order ${order.code} for ${order.customer} assigned to ${order.godownName}.',
          code: order.code,
        ),
      );
    } else {
      showAppMessage(context, erp.errorMessage ?? 'Order creation failed.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final erp = context.watch<ErpProvider>();
    final totalRev = erp.orders
        .where((o) => o.status != 'cancelled')
        .fold<double>(0, (s, o) => s + o.totalValue);
    final pendingCount = erp.orders.where((o) => o.status == 'pending').length;

    return Scaffold(
      drawer: const ErpDrawer(currentRoute: '/orders'),
      appBar: AppBar(title: const Text('Outward & Sales Orders')),
      floatingActionButton: auth.canCreateOrders
          ? FloatingActionButton.extended(
              onPressed: _openCreateOrder,
              icon: const Icon(Icons.add),
              label: const Text('New Order'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => context.read<ErpProvider>().loadOrders(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: KpiCard(
                    icon: Icons.currency_rupee,
                    label: 'Total Order Value',
                    value: formatInr(totalRev),
                    valueColor: ErpColors.green,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: KpiCard(
                    icon: Icons.pending_actions,
                    label: 'Pending Orders',
                    value: '$pendingCount',
                    valueColor: ErpColors.amber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (erp.isLoading && erp.orders.isEmpty)
              const LoadingView(message: 'Loading orders…')
            else if (erp.orders.isEmpty)
              EmptyView(
                message: 'No sales orders yet.',
                actionLabel: auth.canCreateOrders ? 'Create Order' : null,
                onAction: auth.canCreateOrders ? _openCreateOrder : null,
              )
            else
              for (final o in erp.orders)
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
                                child: Text(o.code,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(o.customer,
                                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                              ),
                              StatusTag(o.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${o.product} · ${formatQty(o.quantity)} ${o.unit} · ${o.godownName}',
                            style: const TextStyle(fontSize: 12.5, color: ErpColors.text2),
                          ),
                          if (o.totalValue > 0 || o.deliveryAddress.isNotEmpty)
                            Text(
                              '${o.totalValue > 0 ? formatInr(o.totalValue) : ''}'
                              '${o.totalValue > 0 && o.deliveryAddress.isNotEmpty ? ' · ' : ''}'
                              '${o.deliveryAddress}',
                              style: const TextStyle(fontSize: 12, color: ErpColors.text3),
                            ),
                          if (o.status != 'delivered' && o.status != 'cancelled') ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              children: [
                                if (o.status == 'pending')
                                  OutlinedButton(
                                    onPressed: () => erp.updateOrderStatus(o.id, 'dispatched'),
                                    child: const Text('Dispatch', style: TextStyle(fontSize: 12)),
                                  ),
                                if (o.status != 'in-transit')
                                  OutlinedButton(
                                    onPressed: () => erp.updateOrderStatus(o.id, 'in-transit'),
                                    child: const Text('In Transit', style: TextStyle(fontSize: 12)),
                                  ),
                                OutlinedButton(
                                  onPressed: () => erp.updateOrderStatus(o.id, 'delivered'),
                                  child: const Text('Delivered',
                                      style: TextStyle(fontSize: 12, color: ErpColors.green)),
                                ),
                                if (auth.canManage)
                                  OutlinedButton(
                                    onPressed: () => erp.updateOrderStatus(o.id, 'cancelled'),
                                    child: const Text('Cancel',
                                        style: TextStyle(fontSize: 12, color: ErpColors.red)),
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
