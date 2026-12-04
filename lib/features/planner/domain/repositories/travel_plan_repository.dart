import '../entities/travel_plan.dart';

abstract class TravelPlanRepository {
  TravelPlan createPreviewPlan({
    required String destination,
    required int dayCount,
    required int travelerCount,
    required int totalBudget,
    required List<String> interests,
  });
}
