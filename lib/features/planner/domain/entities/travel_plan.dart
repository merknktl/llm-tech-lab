class TravelPlan {
  const TravelPlan({
    required this.destination,
    required this.dayCount,
    required this.travelerCount,
    required this.totalBudget,
    required this.interests,
    required this.hotelName,
    required this.routeSummary,
    required this.dailyPlans,
    required this.budgetBreakdown,
  });

  final String destination;
  final int dayCount;
  final int travelerCount;
  final int totalBudget;
  final List<String> interests;
  final String hotelName;
  final String routeSummary;
  final List<DailyPlan> dailyPlans;
  final BudgetBreakdown budgetBreakdown;
}

class DailyPlan {
  const DailyPlan({
    required this.day,
    required this.title,
    required this.items,
    required this.estimatedCost,
  });

  final int day;
  final String title;
  final List<String> items;
  final int estimatedCost;
}

class BudgetBreakdown {
  const BudgetBreakdown({
    required this.hotel,
    required this.transport,
    required this.food,
    required this.activities,
    required this.reserve,
  });

  final int hotel;
  final int transport;
  final int food;
  final int activities;
  final int reserve;

  int get total => hotel + transport + food + activities + reserve;
}
