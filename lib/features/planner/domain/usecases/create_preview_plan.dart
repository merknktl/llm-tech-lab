import '../entities/travel_plan.dart';
import '../repositories/travel_plan_repository.dart';

class CreatePreviewPlan {
  const CreatePreviewPlan(this._repository);

  final TravelPlanRepository _repository;

  TravelPlan call({
    required String destination,
    required int dayCount,
    required int travelerCount,
    required int totalBudget,
    required List<String> interests,
  }) {
    return _repository.createPreviewPlan(
      destination: destination,
      dayCount: dayCount,
      travelerCount: travelerCount,
      totalBudget: totalBudget,
      interests: interests,
    );
  }
}
