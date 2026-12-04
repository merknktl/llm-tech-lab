import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../analysis/presentation/pages/analysis_page.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../dashboard/presentation/pages/dashboard_page.dart';
import '../../../planner/domain/entities/travel_plan.dart';
import '../../../planner/presentation/pages/itinerary_page.dart';
import '../../../planner/presentation/pages/trip_planner_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../recommendations/domain/entities/ai_recommendation.dart';
import '../../../recommendations/presentation/pages/recommendations_page.dart';
import '../../../chatbot/presentation/widgets/chatbot_edge_rail.dart';
import '../../../chatbot/presentation/widgets/travel_chatbot_sheet.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.user,
    required this.onLogout,
  });

  final AppUser user;
  final VoidCallback onLogout;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  TravelPlan? _activePlan;
  AiRecommendation? _activeRecommendation;
  List<AiRecommendation> _recommendations = [];

  @override
  void initState() {
    super.initState();
    _loadRecommendations();
  }

  void _setPlan(TravelPlan plan) {
    setState(() {
      _activePlan = plan;
      _selectedIndex = 3;
    });
  }

  void _addRecommendation(AiRecommendation recommendation) {
    setState(() {
      _activeRecommendation = recommendation;
      _recommendations = [recommendation, ..._recommendations];
      _selectedIndex = 3;
    });
    _saveRecommendation(recommendation).catchError((_) {});
  }

  Future<void> _loadRecommendations() async {
    if (widget.user.email.isEmpty) {
      return;
    }

    final QuerySnapshot<Map<String, dynamic>> snapshot;

    try {
      snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.email)
          .collection('recommendations')
          .orderBy('createdAt', descending: true)
          .limit(25)
          .get();
    } catch (_) {
      return;
    }

    if (!mounted) {
      return;
    }

    final loadedRecommendations = snapshot.docs.map((doc) {
      final data = doc.data();
      final createdAt = data['createdAt'];

      return AiRecommendation(
        destination: data['destination'] as String? ?? 'Gezi önerisi',
        dayCount: data['dayCount'] as int? ?? 1,
        travelerCount: data['travelerCount'] as int? ?? 1,
        totalBudget: data['totalBudget'] as int? ?? 0,
        interests: (data['interests'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .toList(),
        content: data['content'] as String? ?? '',
        createdAt: createdAt is Timestamp
            ? createdAt.toDate()
            : DateTime.tryParse(createdAt?.toString() ?? '') ?? DateTime.now(),
      );
    }).toList();

    setState(() {
      _recommendations = _mergeRecommendations(
        current: _recommendations,
        loaded: loadedRecommendations,
      );
    });
  }

  Future<void> _saveRecommendation(AiRecommendation recommendation) async {
    if (widget.user.email.isEmpty) {
      return;
    }

    await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.user.email)
        .collection('recommendations')
        .add({
      'destination': recommendation.destination,
      'dayCount': recommendation.dayCount,
      'travelerCount': recommendation.travelerCount,
      'totalBudget': recommendation.totalBudget,
      'interests': recommendation.interests,
      'content': recommendation.content,
      'createdAt': Timestamp.fromDate(recommendation.createdAt),
    });
  }

  List<AiRecommendation> _mergeRecommendations({
    required List<AiRecommendation> current,
    required List<AiRecommendation> loaded,
  }) {
    final byKey = <String, AiRecommendation>{};

    for (final recommendation in [...current, ...loaded]) {
      byKey[_recommendationKey(recommendation)] = recommendation;
    }

    final merged = byKey.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return merged;
  }

  String _recommendationKey(AiRecommendation recommendation) {
    return '${recommendation.destination}|${recommendation.createdAt.toIso8601String()}';
  }

  @override
  Widget build(BuildContext context) {
    const destinations = [
      NavigationDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard_rounded),
        label: 'Panel',
      ),
      NavigationDestination(
        icon: Icon(Icons.tune_rounded),
        selectedIcon: Icon(Icons.travel_explore_rounded),
        label: 'Planla',
      ),
      NavigationDestination(
        icon: Icon(Icons.lightbulb_outline_rounded),
        selectedIcon: Icon(Icons.lightbulb_rounded),
        label: 'Öneriler',
      ),
      NavigationDestination(
        icon: Icon(Icons.analytics_outlined),
        selectedIcon: Icon(Icons.analytics_rounded),
        label: 'Analiz',
      ),
      NavigationDestination(
        icon: Icon(Icons.route_outlined),
        selectedIcon: Icon(Icons.route_rounded),
        label: 'Rota',
      ),
      NavigationDestination(
        icon: Icon(Icons.person_outline_rounded),
        selectedIcon: Icon(Icons.person_rounded),
        label: 'Profil',
      ),
    ];

    final pages = [
      DashboardPage(
        user: widget.user,
        activePlan: _activePlan,
        onCreatePlan: () => setState(() => _selectedIndex = 1),
      ),
      TripPlannerPage(
        onPlanCreated: _setPlan,
        onRecommendationCreated: _addRecommendation,
      ),
      RecommendationsPage(recommendations: List.unmodifiable(_recommendations)),
      AnalysisPage(
        plan: _activePlan,
        recommendation: _activeRecommendation,
        onCreatePlan: () => setState(() => _selectedIndex = 1),
      ),
      ItineraryPage(
        plan: _activePlan,
        onCreatePlan: () => setState(() => _selectedIndex = 1),
      ),
      ProfilePage(
        user: widget.user,
        onLogout: widget.onLogout,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;

        return Scaffold(
          body: Row(
            children: [
              if (isWide)
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) => setState(() => _selectedIndex = index),
                  extended: constraints.maxWidth >= 1120,
                  backgroundColor: AppColors.paper,
                  indicatorColor: AppColors.mint.withValues(alpha: .55),
                  destinations: destinations
                      .map(
                        (item) => NavigationRailDestination(
                          icon: item.icon,
                          selectedIcon: item.selectedIcon,
                          label: Text(item.label),
                        ),
                      )
                      .toList(),
                ),
              Expanded(
                child: Builder(
                  builder: (context) {
                    final media = MediaQuery.of(context);
                    final bottomInset = media.padding.bottom +
                        (isWide ? 16.0 : kBottomNavigationBarHeight + 4);

                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        pages[_selectedIndex],
                        Positioned.fill(
                          child: SafeArea(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: 8,
                                  top: media.padding.top * 0.2,
                                  bottom: bottomInset,
                                ),
                                child: ChatbotEdgeRail(
                                  onSelect: (k) => TravelChatbotSheet.show(context, kind: k),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) => setState(() => _selectedIndex = index),
                  destinations: destinations,
                ),
        );
      },
    );
  }
}
