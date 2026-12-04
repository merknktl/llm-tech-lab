import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../analysis/presentation/widgets/travel_analysis_panel.dart';
import '../../domain/entities/ai_recommendation.dart';

class RecommendationsPage extends StatelessWidget {
  const RecommendationsPage({
    super.key,
    required this.recommendations,
  });

  final List<AiRecommendation> recommendations;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Geçmiş öneriler')),
      body: recommendations.isEmpty
          ? const _EmptyRecommendations()
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              itemCount: recommendations.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                return _RecommendationHistoryCard(
                  recommendation: recommendations[index],
                );
              },
            ),
    );
  }
}

class _EmptyRecommendations extends StatelessWidget {
  const _EmptyRecommendations();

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
                Icons.history_rounded,
                size: 54,
                color: AppColors.teal,
              ),
              const SizedBox(height: 14),
              Text(
                'Henüz AI önerisi yok',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Planla sayfasında AI plan önizlemesi oluşturunca Gemini önerileri burada listelenir.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.slate,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecommendationHistoryCard extends StatelessWidget {
  const _RecommendationHistoryCard({required this.recommendation});

  final AiRecommendation recommendation;

  @override
  Widget build(BuildContext context) {
    final content = _RecommendationContentCard(recommendation: recommendation);
    final analysis = TravelAnalysisPanel(
      destination: recommendation.destination,
      dayCount: recommendation.dayCount,
      travelerCount: recommendation.travelerCount,
      totalBudget: recommendation.totalBudget,
      interests: recommendation.interests,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;

        return isWide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: content),
                  const SizedBox(width: 12),
                  Expanded(flex: 5, child: analysis),
                ],
              )
            : Column(
                children: [
                  content,
                  const SizedBox(height: 12),
                  analysis,
                ],
              );
      },
    );
  }
}

class _RecommendationContentCard extends StatelessWidget {
  const _RecommendationContentCard({required this.recommendation});

  final AiRecommendation recommendation;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recommendation.destination,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _summaryLine(recommendation),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.slate,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: recommendation.interests
                  .map(
                    (interest) => Chip(
                      label: Text(interest),
                      avatar: const Icon(Icons.star_outline_rounded, size: 16),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 14),
            Text(
              recommendation.content.trim().isEmpty
                  ? 'Öneri metni hazırlanamadı. Planla sayfasından yeniden AI plan önizlemesi oluşturabilirsiniz.'
                  : recommendation.content,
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

  String _summaryLine(AiRecommendation recommendation) {
    final createdAt = recommendation.createdAt;
    final hour = createdAt.hour.toString().padLeft(2, '0');
    final minute = createdAt.minute.toString().padLeft(2, '0');

    return '${recommendation.dayCount} gün, ${recommendation.travelerCount} kişi, '
        '${CurrencyFormatter.tryFormat(recommendation.totalBudget)} • $hour:$minute';
  }
}
