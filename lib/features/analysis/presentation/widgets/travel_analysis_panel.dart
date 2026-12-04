import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../planner/domain/entities/travel_plan.dart';

class TravelAnalysisPanel extends StatelessWidget {
  const TravelAnalysisPanel({
    super.key,
    required this.destination,
    required this.dayCount,
    required this.travelerCount,
    required this.totalBudget,
    required this.interests,
    this.breakdown,
  });

  final String destination;
  final int dayCount;
  final int travelerCount;
  final int totalBudget;
  final List<String> interests;
  final BudgetBreakdown? breakdown;

  @override
  Widget build(BuildContext context) {
    final safeDayCount = dayCount <= 0 ? 1 : dayCount;
    final safeTravelerCount = travelerCount <= 0 ? 1 : travelerCount;
    final dailyBudget = (totalBudget / safeDayCount).round();
    final perPersonDailyBudget =
        (totalBudget / safeDayCount / safeTravelerCount).round();
    final score = _score(perPersonDailyBudget);
    final currentBreakdown = breakdown ?? _fallbackBreakdown(totalBudget);
    final risks = _risks(perPersonDailyBudget, currentBreakdown.reserve);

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
                    color: AppColors.saffron.withValues(alpha: .18),
                    borderRadius: const BorderRadius.all(Radius.circular(8)),
                  ),
                  child: const Icon(Icons.analytics_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Karar analizi',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$destination için bütçe, süre ve kişi sayısı birlikte değerlendirildi.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.slate,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _MetricTile(
                  icon: Icons.speed_rounded,
                  label: 'Uygunluk',
                  value: '$score / 100',
                  color: AppColors.teal,
                ),
                _MetricTile(
                  icon: Icons.today_outlined,
                  label: 'Günlük bütçe',
                  value: CurrencyFormatter.tryFormat(dailyBudget),
                  color: AppColors.sky,
                ),
                _MetricTile(
                  icon: Icons.person_outline_rounded,
                  label: 'Kişi/gün',
                  value: CurrencyFormatter.tryFormat(perPersonDailyBudget),
                  color: AppColors.coral,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'Bütçe akışı',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 10),
            _BudgetLine(
              label: 'Konaklama',
              amount: currentBreakdown.hotel,
              total: totalBudget,
              color: AppColors.teal,
            ),
            _BudgetLine(
              label: 'Ulaşım',
              amount: currentBreakdown.transport,
              total: totalBudget,
              color: AppColors.sky,
            ),
            _BudgetLine(
              label: 'Yeme içme',
              amount: currentBreakdown.food,
              total: totalBudget,
              color: AppColors.coral,
            ),
            _BudgetLine(
              label: 'Aktivite',
              amount: currentBreakdown.activities,
              total: totalBudget,
              color: AppColors.saffron,
            ),
            _BudgetLine(
              label: 'Yedek',
              amount: currentBreakdown.reserve,
              total: totalBudget,
              color: AppColors.mint,
            ),
            const SizedBox(height: 16),
            Text(
              'Analiz sonucu',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              _decisionText(score, perPersonDailyBudget),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.slate,
                    height: 1.4,
                  ),
            ),
            if (risks.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...risks.map(
                (risk) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: AppColors.coral,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          risk,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.slate,
                                  ),
                        ),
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

  int _score(int perPersonDailyBudget) {
    var score = 45;

    if (perPersonDailyBudget >= 900) score += 12;
    if (perPersonDailyBudget >= 1600) score += 14;
    if (perPersonDailyBudget >= 2800) score += 12;
    if (dayCount >= 3) score += 7;
    if (interests.length >= 2) score += 6;
    if ((breakdown?.reserve ?? totalBudget * .08) >= totalBudget * .07) {
      score += 4;
    }

    return score.clamp(35, 100).toInt();
  }

  String _decisionText(int score, int perPersonDailyBudget) {
    if (score >= 85) {
      return 'Plan güçlü görünüyor. Bütçe, gün sayısı ve ilgi alanları birbiriyle uyumlu; tarihi duraklar ve aktivite bütçesi rahatça planlanabilir.';
    }
    if (score >= 70) {
      return 'Plan yapılabilir. Ana rota korunabilir, ancak konaklama ve aktivite seçimlerinde öncelik belirlemek bütçeyi daha kontrollü tutar.';
    }
    if (perPersonDailyBudget < 900) {
      return 'Plan sıkışık görünüyor. Gün sayısını azaltmak, daha merkezi ekonomik konaklama seçmek veya ücretli aktiviteleri sınırlamak gerekir.';
    }
    return 'Plan orta seviyede. Rota yapılabilir ama yedek bütçe ve şehir içi ulaşım kalemi dikkatli yönetilmeli.';
  }

  List<String> _risks(int perPersonDailyBudget, int reserve) {
    final items = <String>[];

    if (perPersonDailyBudget < 900) {
      items.add('Kişi başı günlük bütçe düşük; müze girişleri ve ulaşım planı sıkışabilir.');
    }
    if (reserve < totalBudget * .06) {
      items.add('Yedek bütçe düşük; beklenmeyen harcamalar için küçük bir pay artırılmalı.');
    }
    if (dayCount > 5 && totalBudget / dayCount < 2500) {
      items.add('Gün sayısı arttıkça günlük harcama alanı daralıyor.');
    }

    return items;
  }

  BudgetBreakdown _fallbackBreakdown(int budget) {
    final hotel = (budget * .36).round();
    final transport = (budget * .18).round();
    final food = (budget * .22).round();
    final activities = (budget * .16).round();

    return BudgetBreakdown(
      hotel: hotel,
      transport: transport,
      food: food,
      activities: activities,
      reserve: budget - hotel - transport - food - activities,
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: const BorderRadius.all(Radius.circular(8)),
        border: Border.all(color: color.withValues(alpha: .24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 10),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.slate,
                ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _BudgetLine extends StatelessWidget {
  const _BudgetLine({
    required this.label,
    required this.amount,
    required this.total,
    required this.color,
  });

  final String label;
  final int amount;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final value = total <= 0 ? 0.0 : (amount / total).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          Row(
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
                CurrencyFormatter.tryFormat(amount),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            minHeight: 7,
            value: value,
            borderRadius: const BorderRadius.all(Radius.circular(8)),
            backgroundColor: AppColors.border,
            color: color,
          ),
        ],
      ),
    );
  }
}
