import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../planner/domain/entities/travel_plan.dart';
import '../../../recommendations/domain/entities/ai_recommendation.dart';
import '../widgets/travel_analysis_panel.dart';

class AnalysisPage extends StatelessWidget {
  const AnalysisPage({
    super.key,
    required this.plan,
    required this.recommendation,
    required this.onCreatePlan,
  });

  final TravelPlan? plan;
  final AiRecommendation? recommendation;
  final VoidCallback onCreatePlan;

  @override
  Widget build(BuildContext context) {
    final currentPlan = plan;

    return Scaffold(
      appBar: AppBar(title: const Text('Tatil analizi')),
      body: currentPlan == null
          ? _EmptyAnalysis(onCreatePlan: onCreatePlan)
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                _AnalysisHeader(plan: currentPlan),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 920;
                    final analysis = TravelAnalysisPanel(
                      destination: currentPlan.destination,
                      dayCount: currentPlan.dayCount,
                      travelerCount: currentPlan.travelerCount,
                      totalBudget: currentPlan.totalBudget,
                      interests: currentPlan.interests,
                      breakdown: currentPlan.budgetBreakdown,
                    );
                    final aiText = _AiRecommendationCard(
                      recommendation: recommendation,
                    );

                    return isWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 5, child: analysis),
                              const SizedBox(width: 16),
                              Expanded(flex: 6, child: aiText),
                            ],
                          )
                        : Column(
                            children: [
                              analysis,
                              const SizedBox(height: 16),
                              aiText,
                            ],
                          );
                  },
                ),
              ],
            ),
    );
  }
}

class _EmptyAnalysis extends StatelessWidget {
  const _EmptyAnalysis({required this.onCreatePlan});

  final VoidCallback onCreatePlan;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.analytics_outlined,
                size: 54,
                color: AppColors.teal,
              ),
              const SizedBox(height: 14),
              Text(
                'Analiz henüz hazır değil',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tatil planı oluşturunca bütçe, kişi sayısı, gün ve ilgi alanlarına göre analiz burada açılır.',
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

class _AnalysisHeader extends StatelessWidget {
  const _AnalysisHeader({required this.plan});

  final TravelPlan plan;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            const Icon(
              Icons.fact_check_outlined,
              color: AppColors.teal,
              size: 42,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${plan.destination} karar analizi',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Analiz olmadan tatil planı eksik kalır; bu ekran bütçe akışını, riskleri ve uygunluğu birlikte gösterir.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.slate,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiRecommendationCard extends StatelessWidget {
  const _AiRecommendationCard({required this.recommendation});

  final AiRecommendation? recommendation;

  @override
  Widget build(BuildContext context) {
    final content = recommendation?.content.trim();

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
                    color: AppColors.teal.withValues(alpha: .12),
                    borderRadius: const BorderRadius.all(Radius.circular(8)),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.teal,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'AI önerisi',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              content == null || content.isEmpty
                  ? 'Öneri metni hazırlanamadı, ancak analiz kartı bütçe ve süre kararını değerlendirdi.'
                  : content,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.ink,
                    height: 1.45,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
