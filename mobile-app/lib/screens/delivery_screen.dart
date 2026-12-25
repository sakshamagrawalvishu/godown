import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/erp_theme.dart';
import '../providers/erp_provider.dart';
import '../widgets/erp_widgets.dart';
import '../widgets/state_views.dart';

class DeliveryScreen extends StatefulWidget {
  const DeliveryScreen({super.key});

  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ErpProvider>().loadOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    final erp = context.watch<ErpProvider>();
    final deliveries = erp.orders.where((o) => o.status != 'cancelled').toList();
    final delivered = deliveries.where((o) => o.status == 'delivered').length;
    final inTransit = deliveries.where((o) => o.status == 'in-transit').length;
    final pending = deliveries.where((o) => o.status == 'pending' || o.status == 'dispatched').length;

    return Scaffold(
      drawer: const ErpDrawer(currentRoute: '/delivery'),
      appBar: AppBar(title: const Text('Delivery Schedule')),
      body: RefreshIndicator(
        onRefresh: () => context.read<ErpProvider>().loadOrders(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.6,
              children: [
                KpiCard(icon: Icons.local_shipping_outlined, label: 'Total', value: '${deliveries.length}'),
                KpiCard(icon: Icons.check_circle_outline, label: 'Completed', value: '$delivered', valueColor: ErpColors.green),
                KpiCard(icon: Icons.route, label: 'In Transit', value: '$inTransit', valueColor: ErpColors.cyan),
                KpiCard(icon: Icons.schedule, label: 'Pending', value: '$pending', valueColor: ErpColors.amber),
              ],
            ),
            const SizedBox(height: 16),
            if (erp.isLoading && deliveries.isEmpty)
              const LoadingView(message: 'Loading delivery schedule…')
            else if (deliveries.isEmpty)
              const EmptyView(message: 'No deliveries scheduled yet. Create a sales order to schedule a delivery.')
            else
              for (final d in deliveries)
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
                              Expanded(
                                child: Text(d.customer,
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                              ),
                              StatusTag(d.status),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('${d.product} · ${formatQty(d.quantity)} ${d.unit}',
                              style: const TextStyle(color: ErpColors.text2, fontSize: 12.5)),
                          if (d.deliveryAddress.isNotEmpty)
                            Text(d.deliveryAddress,
                                style: const TextStyle(color: ErpColors.text3, fontSize: 12)),
                          if (d.timeSlot.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text('Slot: ${d.timeSlot}',
                                  style: const TextStyle(color: ErpColors.cyan, fontSize: 12)),
                            ),
                          if (d.status != 'delivered') ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                if (d.status != 'in-transit')
                                  OutlinedButton(
                                    onPressed: () => erp.updateOrderStatus(d.id, 'in-transit'),
                                    child: const Text('Start Delivery', style: TextStyle(fontSize: 12)),
                                  ),
                                const SizedBox(width: 8),
                                FilledButton.tonalIcon(
                                  onPressed: () => erp.updateOrderStatus(d.id, 'delivered'),
                                  icon: const Icon(Icons.check, size: 16, color: ErpColors.green),
                                  label: const Text('Mark Delivered', style: TextStyle(fontSize: 12)),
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
