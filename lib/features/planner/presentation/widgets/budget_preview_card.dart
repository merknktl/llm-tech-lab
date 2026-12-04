import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';

class BudgetPreviewCard extends StatelessWidget {
  const BudgetPreviewCard({
    super.key,
    required this.budget,
    required this.dayCount,
    required this.travelerCount,
  });

  final int budget;
  final int dayCount;
  final int travelerCount;

  @override
  Widget build(BuildContext context) {
    final daily = dayCount == 0 ? 0 : (budget / dayCount).round();
    final perPerson = travelerCount == 0 ? 0 : (budget / travelerCount).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.saffron.withValues(alpha: .2),
                    borderRadius: const BorderRadius.all(Radius.circular(8)),
                  ),
                  child: const Icon(Icons.account_balance_wallet_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Bütçe önizlemesi',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _PreviewLine(label: 'Toplam', value: CurrencyFormatter.tryFormat(budget)),
            _PreviewLine(label: 'Günlük', value: CurrencyFormatter.tryFormat(daily)),
            _PreviewLine(label: 'Kişi başı', value: CurrencyFormatter.tryFormat(perPerson)),
            const SizedBox(height: 14),
            LinearProgressIndicator(
              minHeight: 8,
              borderRadius: const BorderRadius.all(Radius.circular(8)),
              value: budget <= 0 ? .05 : .76,
              backgroundColor: AppColors.border,
              color: AppColors.teal,
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewLine extends StatelessWidget {
  const _PreviewLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.slate,
                  ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
