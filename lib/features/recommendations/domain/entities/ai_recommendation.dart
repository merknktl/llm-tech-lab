class AiRecommendation {
  const AiRecommendation({
    required this.destination,
    required this.dayCount,
    required this.travelerCount,
    required this.totalBudget,
    required this.interests,
    required this.content,
    required this.createdAt,
  });

  final String destination;
  final int dayCount;
  final int travelerCount;
  final int totalBudget;
  final List<String> interests;
  final String content;
  final DateTime createdAt;
}
