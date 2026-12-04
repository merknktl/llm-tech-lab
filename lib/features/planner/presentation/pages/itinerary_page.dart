import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/widgets/section_title.dart';
import '../../domain/entities/travel_plan.dart';
import '../widgets/budget_breakdown_chart.dart';
import '../widgets/daily_plan_tile.dart';

class ItineraryPage extends StatelessWidget {
  const ItineraryPage({
    super.key,
    required this.plan,
    required this.onCreatePlan,
  });

  final TravelPlan? plan;
  final VoidCallback onCreatePlan;

  @override
  Widget build(BuildContext context) {
    final currentPlan = plan;

    return Scaffold(
      appBar: AppBar(title: const Text('Rota ve maliyet')),
      body: currentPlan == null
          ? _EmptyItinerary(onCreatePlan: onCreatePlan)
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                _PlanSummary(plan: currentPlan),
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 900;
                    final chart = BudgetBreakdownChart(
                      breakdown: currentPlan.budgetBreakdown,
                    );
                    final hotel = _HotelCard(plan: currentPlan);

                    return isWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: chart),
                              const SizedBox(width: 16),
                              Expanded(child: hotel),
                            ],
                          )
                        : Column(
                            children: [
                              chart,
                              const SizedBox(height: 16),
                              hotel,
                            ],
                          );
                  },
                ),
                const SizedBox(height: 24),
                const SectionTitle(title: 'Günlük akış'),
                const SizedBox(height: 12),
                ...currentPlan.dailyPlans.map(
                  (day) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: DailyPlanTile(day: day),
                  ),
                ),
              ],
            ),
    );
  }
}

class _EmptyItinerary extends StatelessWidget {
  const _EmptyItinerary({required this.onCreatePlan});

  final VoidCallback onCreatePlan;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.route_rounded, size: 54, color: AppColors.teal),
              const SizedBox(height: 14),
              Text(
                'Rota henüz hazır değil',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Bütçe ve ilgi alanlarıyla bir plan oluşturunca otel, rota ve maliyet burada görünür.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.slate,
                    ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onCreatePlan,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Plan oluştur'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanSummary extends StatelessWidget {
  const _PlanSummary({required this.plan});

  final TravelPlan plan;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.explore_rounded, color: AppColors.teal),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    plan.destination,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${plan.dayCount} gün, ${plan.travelerCount} kişi • ${CurrencyFormatter.tryFormat(plan.totalBudget)}',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.slate,
                  ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: plan.interests
                  .map(
                    (item) => Chip(
                      label: Text(item),
                      avatar: const Icon(Icons.star_outline_rounded, size: 16),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _HotelCard extends StatelessWidget {
  const _HotelCard({required this.plan});

  final TravelPlan plan;

  @override
  Widget build(BuildContext context) {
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
                    color: AppColors.coral.withValues(alpha: .16),
                    borderRadius: const BorderRadius.all(Radius.circular(8)),
                  ),
                  child: const Icon(Icons.hotel_rounded, color: AppColors.coral),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    plan.hotelName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              plan.routeSummary,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.slate,
                  ),
            ),
            const SizedBox(height: 14),
            const Row(
              children: [
                Icon(Icons.wifi_rounded, size: 18),
                SizedBox(width: 8),
                Text('Wi-Fi'),
                SizedBox(width: 18),
                Icon(Icons.breakfast_dining_rounded, size: 18),
                SizedBox(width: 8),
                Text('Kahvaltı'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
