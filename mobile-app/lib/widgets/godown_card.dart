import 'package:flutter/material.dart';

import '../core/erp_theme.dart';
import '../models/godown.dart';
import '../widgets/erp_widgets.dart';

class GodownCard extends StatelessWidget {
  final Godown godown;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const GodownCard({
    super.key,
    required this.godown,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: ErpColors.tint(ErpColors.accent),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.warehouse, color: ErpColors.accent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(godown.name,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        Text(godown.location,
                            style: const TextStyle(fontSize: 12, color: ErpColors.text2)),
                      ],
                    ),
                  ),
                  if (godown.lowStockCount > 0) StatusTag('${godown.lowStockCount} Low', color: ErpColors.red),
                  if (onEdit != null)
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 19, color: ErpColors.text2),
                      onPressed: onEdit,
                    ),
                  if (onDelete != null)
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 19, color: ErpColors.red),
                      onPressed: onDelete,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              CapacityBar(
                name: '${godown.itemCount} items · Value ${formatInr(godown.stockValue)}',
                percent: godown.utilizationPercent,
                rightLabel: '${godown.utilizationPercent}% used',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
