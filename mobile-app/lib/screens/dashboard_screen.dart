import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/erp_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/erp_provider.dart';
import '../widgets/erp_widgets.dart';
import '../widgets/state_views.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ErpProvider>().loadDashboard();
    });
  }

  void _showAlertsModal(BuildContext context, ErpProvider erp) {
    final low = erp.dashboard?.lowStockAlerts ?? [];
    final dead = erp.dashboard?.deadInventoryAlerts ?? [];
    showModalBottomSheet(
      context: context,
      backgroundColor: ErpColors.bg2,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          shrinkWrap: true,
          children: [
            const Text('Alerts & Notifications',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            if (low.isEmpty && dead.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text('All clear! No stock alerts right now.',
                    style: TextStyle(color: ErpColors.text2)),
              ),
            for (final a in low)
              _AlertTile(
                color: ErpColors.red,
                icon: Icons.warning_amber_rounded,
                title: 'Low Stock: ${a['itemName']}',
                subtitle:
                    '${a['godownName']} · ${a['quantity']} ${a['unit']} left (min: ${a['minStock']})',
              ),
            for (final d in dead)
              _AlertTile(
                color: ErpColors.amber,
                icon: Icons.schedule,
                title: 'Dead Inventory: ${d['itemName']}',
                subtitle:
                    '${d['godownName']} · ${d['quantity']} ${d['unit']} · Idle ${d['daysIdle']} days',
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final erp = context.watch<ErpProvider>();
    final dash = erp.dashboard;
    final alertCount =
        (dash?.kpiInt('lowStockCount') ?? 0) + (dash?.kpiInt('deadInventoryCount') ?? 0);

    return Scaffold(
      drawer: const ErpDrawer(currentRoute: '/dashboard'),
      appBar: AppBar(
        title: Text(auth.user?.displayBusiness ?? 'Dashboard'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: IconButton(
              tooltip: 'Alerts',
              icon: Badge(
                isLabelVisible: alertCount > 0,
                backgroundColor: ErpColors.red,
                label: Text('$alertCount', style: const TextStyle(fontSize: 10)),
                child: const Icon(Icons.notifications_outlined),
              ),
              onPressed: () => _showAlertsModal(context, erp),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<ErpProvider>().loadDashboard(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (erp.isLoading && dash == null)
              const LoadingView(message: 'Loading live ERP dashboard…')
            else if (erp.errorMessage != null && dash == null)
              ErrorView(
                message: erp.errorMessage!,
                onRetry: () => context.read<ErpProvider>().loadDashboard(),
              )
            else ...[
              // Quick Actions
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (auth.canEditStock) ...[
                      FilledButton.icon(
                        onPressed: () => context.go('/inward'),
                        icon: const Icon(Icons.move_to_inbox, size: 17),
                        label: const Text('Inward'),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (auth.canCreateOrders) ...[
                      OutlinedButton.icon(
                        onPressed: () => context.go('/orders'),
                        icon: const Icon(Icons.outbox, size: 17),
                        label: const Text('New Order'),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (auth.canEditStock) ...[
                      OutlinedButton.icon(
                        onPressed: () => context.go('/transfers'),
                        icon: const Icon(Icons.swap_horiz, size: 17),
                        label: const Text('Transfer'),
                      ),
                      const SizedBox(width: 8),
                    ],
                    OutlinedButton.icon(
                      onPressed: () => context.go('/stock'),
                      icon: const Icon(Icons.exposure, size: 17),
                      label: const Text('Adjust +/-'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // KPI Grid
              GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.48,
                children: [
                  KpiCard(
                    icon: Icons.warehouse_outlined,
                    label: 'Total Stock Value',
                    value: formatInr(dash?.kpiDouble('totalStockValue') ?? 0),
                    sub: '${dash?.kpiInt('totalItems') ?? 0} items · ${dash?.kpiInt('totalGodowns') ?? 0} godowns',
                    onTap: () => context.go('/stock'),
                  ),
                  KpiCard(
                    icon: Icons.receipt_long_outlined,
                    label: "Today's Sales",
                    value: formatInr(dash?.kpiDouble('todaySales') ?? 0),
                    sub: '${dash?.kpiInt('todayOrderCount') ?? 0} orders today',
                    valueColor: ErpColors.green,
                    onTap: () => context.go('/orders'),
                  ),
                  KpiCard(
                    icon: Icons.warning_amber_rounded,
                    label: 'Low Stock Alerts',
                    value: '${dash?.kpiInt('lowStockCount') ?? 0}',
                    sub: 'Below min stock',
                    valueColor: (dash?.kpiInt('lowStockCount') ?? 0) > 0 ? ErpColors.red : ErpColors.green,
                    onTap: () => _showAlertsModal(context, erp),
                  ),
                  KpiCard(
                    icon: Icons.schedule,
                    label: 'Dead Inventory',
                    value: '${dash?.kpiInt('deadInventoryCount') ?? 0}',
                    sub: 'Idle >30 days',
                    valueColor: (dash?.kpiInt('deadInventoryCount') ?? 0) > 0 ? ErpColors.amber : ErpColors.text,
                    onTap: () => _showAlertsModal(context, erp),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Godown Capacity Summary
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Godown-wise Stock Summary',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  TextButton(onPressed: () => context.go('/godowns'), child: const Text('Manage')),
                ],
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: (dash?.godownSummary.isEmpty ?? true)
                      ? Column(
                          children: [
                            const Text('No godowns yet. Create your first godown to start tracking stock.',
                                style: TextStyle(color: ErpColors.text2, fontSize: 13)),
                            if (auth.canManage) ...[
                              const SizedBox(height: 10),
                              FilledButton.icon(
                                onPressed: () => context.push('/godowns/new'),
                                icon: const Icon(Icons.add, size: 17),
                                label: const Text('Add Godown'),
                              ),
                            ],
                          ],
                        )
                      : Column(
                          children: [
                            for (final g in dash!.godownSummary)
                              InkWell(
                                onTap: () => context.push('/godowns/${g['id']}'),
                                child: CapacityBar(
                                  name: '${g['name']} · ${g['location']}',
                                  percent: (g['utilizationPercent'] is num)
                                      ? (g['utilizationPercent'] as num).toInt()
                                      : 0,
                                  rightLabel:
                                      '${(g['utilizationPercent'] ?? 0)}% · ${formatInr(((g['stockValue'] ?? 0) as num).toDouble())}',
                                ),
                              ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 18),

              // Pending Queues
              if (auth.canManage) ...[
                Row(
                  children: [
                    Expanded(
                      child: KpiCard(
                        icon: Icons.swap_horiz,
                        label: 'In-Transit Transfers',
                        value: '${dash?.kpiInt('pendingTransfers') ?? 0}',
                        valueColor: ErpColors.cyan,
                        onTap: () => context.go('/transfers'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: KpiCard(
                        icon: Icons.shopping_cart_outlined,
                        label: 'Pending POs',
                        value: '${dash?.kpiInt('pendingPurchases') ?? 0}',
                        valueColor: ErpColors.purple,
                        onTap: () => context.go('/purchases'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
              ],

              // Recent Activity Timeline
              const Text('Recent Activity',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: (dash?.recentActivity.isEmpty ?? true)
                      ? const Text('No activity yet. Add stock, orders or transfers to see live logs.',
                          style: TextStyle(color: ErpColors.text2, fontSize: 13))
                      : Column(
                          children: [
                            for (int i = 0; i < dash!.recentActivity.length; i++) ...[
                              _ActivityRow(entry: dash.recentActivity[i]),
                              if (i < dash.recentActivity.length - 1) const Divider(height: 14),
                            ],
                          ],
                        ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;
  const _AlertTile({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ErpColors.tint(color),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13)),
                Text(subtitle, style: const TextStyle(color: ErpColors.text, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final Map<String, dynamic> entry;
  const _ActivityRow({required this.entry});

  Color _dotColor(String type) {
    switch (type) {
      case 'inward':
        return ErpColors.green;
      case 'outward':
        return ErpColors.accent;
      case 'transfer':
        return ErpColors.cyan;
      case 'purchase':
        return ErpColors.purple;
      case 'staff':
        return ErpColors.amber;
      default:
        return ErpColors.text2;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _dotColor((entry['type'] ?? '').toString());
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 5),
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text((entry['title'] ?? '').toString(),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              if ((entry['subtitle'] ?? '').toString().isNotEmpty)
                Text((entry['subtitle'] ?? '').toString(),
                    style: const TextStyle(fontSize: 11.5, color: ErpColors.text2)),
            ],
          ),
        ),
      ],
    );
  }
}
