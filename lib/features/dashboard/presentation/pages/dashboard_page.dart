import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/widgets/section_title.dart';
import '../../../chatbot/presentation/widgets/travel_assistants_menu_button.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../planner/domain/entities/travel_plan.dart';
import '../widgets/dashboard_stat_tile.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    required this.user,
    required this.activePlan,
    required this.onCreatePlan,
  });

  final AppUser user;
  final TravelPlan? activePlan;
  final VoidCallback onCreatePlan;

  @override
  Widget build(BuildContext context) {
    final plan = activePlan;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gezi Cüzdanı'),
        actions: [
          const TravelAssistantsMenuButton(),
          IconButton(
            tooltip: 'Bildirimler',
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _GreetingCard(userName: user.name, onCreatePlan: onCreatePlan),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              DashboardStatTile(
                icon: Icons.payments_outlined,
                label: 'Planlanan bütçe',
                value: plan == null
                    ? '0 TL'
                    : CurrencyFormatter.tryFormat(plan.totalBudget),
                color: AppColors.teal,
              ),
              DashboardStatTile(
                icon: Icons.hotel_outlined,
                label: 'Konaklama',
                value: plan?.hotelName ?? 'Seçilmedi',
                color: AppColors.coral,
              ),
              DashboardStatTile(
                icon: Icons.calendar_month_outlined,
                label: 'Tatil süresi',
                value: plan == null ? '0 gün' : '${plan.dayCount} gün',
                color: AppColors.saffron,
              ),
            ],
          ),
          const SizedBox(height: 24),
          SectionTitle(
            title: 'Aktif plan',
            actionLabel: plan == null ? 'Oluştur' : 'Güncelle',
            onAction: onCreatePlan,
          ),
          const SizedBox(height: 12),
          plan == null ? const _EmptyPlanCard() : _ActivePlanCard(plan: plan),
        ],
      ),
    );
  }
}

class _GreetingCard extends StatelessWidget {
  const _GreetingCard({
    required this.userName,
    required this.onCreatePlan,
  });

  final String userName;
  final VoidCallback onCreatePlan;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Merhaba, $userName',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Bütçeye uygun tatil planını hızlıca hazırla.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.slate,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: onCreatePlan,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Yeni plan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyPlanCard extends StatelessWidget {
  const _EmptyPlanCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            const Icon(Icons.travel_explore_rounded, size: 42, color: AppColors.teal),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
              'Henüz plan yok. İlgi alanlarını ve bütçeni girerek ilk rotanı oluştur.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.slate,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivePlanCard extends StatelessWidget {
  const _ActivePlanCard({required this.plan});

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
                const Icon(Icons.place_rounded, color: AppColors.coral),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    plan.destination,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              plan.routeSummary,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.slate,
                  ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: plan.interests
                  .map(
                    (interest) => Chip(
                      label: Text(interest),
                      avatar: const Icon(Icons.check_circle_outline_rounded, size: 16),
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
