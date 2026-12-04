import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/entities/travel_plan.dart';

class BudgetBreakdownChart extends StatelessWidget {
  const BudgetBreakdownChart({
    super.key,
    required this.breakdown,
  });

  final BudgetBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final items = [
      _BudgetItem('Otel', breakdown.hotel, AppColors.teal),
      _BudgetItem('Ulaşım', breakdown.transport, AppColors.sky),
      _BudgetItem('Yemek', breakdown.food, AppColors.coral),
      _BudgetItem('Etkinlik', breakdown.activities, AppColors.saffron),
      _BudgetItem('Esneklik', breakdown.reserve, AppColors.mint),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Maliyet dağılımı',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(8)),
              child: Row(
                children: items.map((item) {
                  final flex = item.value <= 0 ? 1 : item.value;

                  return Expanded(
                    flex: flex,
                    child: Container(height: 18, color: item.color),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: item.color,
                        borderRadius: const BorderRadius.all(Radius.circular(3)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(item.label)),
                    Text(
                      CurrencyFormatter.tryFormat(item.value),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetItem {
  const _BudgetItem(this.label, this.value, this.color);

  final String label;
  final int value;
  final Color color;
}
