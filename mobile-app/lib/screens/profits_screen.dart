import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/erp_theme.dart';
import '../providers/erp_provider.dart';
import '../widgets/erp_widgets.dart';
import '../widgets/state_views.dart';

class ProfitsScreen extends StatefulWidget {
  const ProfitsScreen({super.key});

  @override
  State<ProfitsScreen> createState() => _ProfitsScreenState();
}

class _ProfitsScreenState extends State<ProfitsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ErpProvider>().loadDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final erp = context.watch<ErpProvider>();
    final dash = erp.dashboard;
    final grossProfit = dash?.kpiDouble('grossProfit') ?? 0;
    final margin = dash?.kpiDouble('marginPercent') ?? 0;
    final purchaseCost = dash?.kpiDouble('purchaseCost') ?? 0;
    final expenses = dash?.kpiDouble('operatingExpenses') ?? 0;
    final productProfits = dash?.productProfits ?? [];
    final godownProfits = dash?.godownProfits ?? [];
    final totalGProfit =
        godownProfits.fold<double>(0, (s, e) => s + ((e['profit'] ?? 0) as num).toDouble());

    return Scaffold(
      drawer: const ErpDrawer(currentRoute: '/profits'),
      appBar: AppBar(title: const Text('Profit Tracking')),
      body: RefreshIndicator(
        onRefresh: () => context.read<ErpProvider>().loadDashboard(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (erp.isLoading && dash == null)
              const LoadingView(message: 'Calculating profits…')
            else ...[
              GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.5,
                children: [
                  KpiCard(
                    icon: Icons.trending_up,
                    label: 'Gross Profit (Month)',
                    value: formatInr(grossProfit),
                    valueColor: grossProfit >= 0 ? ErpColors.green : ErpColors.red,
                  ),
                  KpiCard(
                    icon: Icons.percent,
                    label: 'Margin %',
                    value: '${margin.toStringAsFixed(1)}%',
                  ),
                  KpiCard(
                    icon: Icons.shopping_bag_outlined,
                    label: 'Purchase Cost',
                    value: formatInr(purchaseCost),
                  ),
                  KpiCard(
                    icon: Icons.receipt_outlined,
                    label: 'Operating Expenses',
                    value: formatInr(expenses),
                    valueColor: ErpColors.amber,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text('Product-wise Profit',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: productProfits.isEmpty
                      ? const Text('Add cost & selling prices on stock items and create orders to see live profit tracking.',
                          style: TextStyle(color: ErpColors.text2, fontSize: 13))
                      : Column(
                          children: [
                            for (int i = 0; i < productProfits.length; i++) ...[
                              _ProfitRow(item: productProfits[i]),
                              if (i < productProfits.length - 1) const Divider(height: 14),
                            ],
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 18),
              const Text('Godown-wise Contribution',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: godownProfits.isEmpty
                      ? const Text('No godown profit data this month yet.',
                          style: TextStyle(color: ErpColors.text2, fontSize: 13))
                      : Column(
                          children: [
                            for (final g in godownProfits)
                              CapacityBar(
                                name: (g['godown'] ?? '').toString(),
                                percent: totalGProfit > 0
                                    ? ((((g['profit'] ?? 0) as num).toDouble() / totalGProfit) * 100)
                                        .round()
                                    : 0,
                                rightLabel: formatInr(((g['profit'] ?? 0) as num).toDouble()),
                              ),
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

class _ProfitRow extends StatelessWidget {
  final Map<String, dynamic> item;
  const _ProfitRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final rev = ((item['revenue'] ?? 0) as num).toDouble();
    final cost = ((item['cost'] ?? 0) as num).toDouble();
    final profit = ((item['profit'] ?? 0) as num).toDouble();
    final pct = rev > 0 ? (profit / rev) * 100 : 0;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text((item['product'] ?? '').toString(),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              Text('Rev ${formatInr(rev)} · Cost ${formatInr(cost)}',
                  style: const TextStyle(color: ErpColors.text2, fontSize: 12)),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(formatInr(profit),
                style: TextStyle(
                    color: profit >= 0 ? ErpColors.green : ErpColors.red,
                    fontWeight: FontWeight.w700,
                    fontSize: 14)),
            Text('${pct.toStringAsFixed(1)}%',
                style: const TextStyle(color: ErpColors.text2, fontSize: 11.5)),
          ],
        ),
      ],
    );
  }
}
