import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../chatbot/presentation/widgets/travel_assistants_menu_button.dart';
import '../../data/repositories/mock_travel_plan_repository.dart';
import '../../data/services/gemini_travel_recommendation_service.dart';
import '../../domain/entities/travel_plan.dart';
import '../../domain/usecases/create_preview_plan.dart';
import '../../../recommendations/domain/entities/ai_recommendation.dart';
import '../widgets/budget_preview_card.dart';
import '../widgets/interest_selector.dart';

class TripPlannerPage extends StatefulWidget {
  const TripPlannerPage({
    super.key,
    required this.onPlanCreated,
    required this.onRecommendationCreated,
  });

  final ValueChanged<TravelPlan> onPlanCreated;
  final ValueChanged<AiRecommendation> onRecommendationCreated;

  @override
  State<TripPlannerPage> createState() => _TripPlannerPageState();
}

class _TripPlannerPageState extends State<TripPlannerPage> {
  static const _interests = ['Doğa', 'Tarih', 'Deniz', 'Lezzet', 'Aile', 'Lüks'];

  final _formKey = GlobalKey<FormState>();
  final _destinationController = TextEditingController(text: 'Kapadokya');
  final _budgetController = TextEditingController(text: '35000');
  int _dayCount = 4;
  int _travelerCount = 2;
  final Set<String> _selectedInterests = {'Doğa', 'Tarih', 'Lezzet'};
  final CreatePreviewPlan _createPreviewPlan = const CreatePreviewPlan(
    MockTravelPlanRepository(),
  );
  final GeminiTravelRecommendationService _geminiService =
      const GeminiTravelRecommendationService();
  bool _isGenerating = false;

  @override
  void dispose() {
    _destinationController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  Future<void> _generatePlan() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isGenerating = true);

    final budget = int.parse(
      _budgetController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    final interests = _selectedInterests.toList();
    final basePlan = _createPreviewPlan(
      destination: _destinationController.text,
      dayCount: _dayCount,
      travelerCount: _travelerCount,
      totalBudget: budget,
      interests: interests,
    );
    final dailyBudget = (budget / _dayCount).round();
    final perPersonBudget = (budget / _travelerCount).round();
    final perPersonDailyBudget = (budget / _dayCount / _travelerCount).round();

    try {
      final aiContent = await _geminiService.createRecommendation(
        destination: _destinationController.text.trim(),
        dayCount: _dayCount,
        travelerCount: _travelerCount,
        totalBudget: budget,
        dailyBudget: dailyBudget,
        perPersonBudget: perPersonBudget,
        perPersonDailyBudget: perPersonDailyBudget,
        accommodationBudget: basePlan.budgetBreakdown.hotel,
        transportBudget: basePlan.budgetBreakdown.transport,
        foodBudget: basePlan.budgetBreakdown.food,
        activityBudget: basePlan.budgetBreakdown.activities,
        reserveBudget: basePlan.budgetBreakdown.reserve,
        interests: interests,
      );

      if (!mounted) {
        return;
      }

      final recommendation = AiRecommendation(
        destination: basePlan.destination,
        dayCount: _dayCount,
        travelerCount: _travelerCount,
        totalBudget: budget,
        interests: interests,
        content: aiContent,
        createdAt: DateTime.now(),
      );
      final plan = TravelPlan(
        destination: basePlan.destination,
        dayCount: basePlan.dayCount,
        travelerCount: basePlan.travelerCount,
        totalBudget: basePlan.totalBudget,
        interests: basePlan.interests,
        hotelName: basePlan.hotelName,
        routeSummary: _compactSummary(aiContent),
        dailyPlans: basePlan.dailyPlans,
        budgetBreakdown: basePlan.budgetBreakdown,
      );

      widget.onPlanCreated(plan);
      widget.onRecommendationCreated(recommendation);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('AI önerisi oluşturuldu ve geçmişe eklendi.'),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      final reason = error is GeminiRecommendationException
          ? error.message
          : 'Gemini yanıtı alınamadı';
      final fallbackContent = _buildDetailedFallbackRecommendation(
        plan: basePlan,
        dailyBudget: dailyBudget,
        perPersonBudget: perPersonBudget,
        perPersonDailyBudget: perPersonDailyBudget,
      );
      final fallbackRecommendation = AiRecommendation(
        destination: basePlan.destination,
        dayCount: _dayCount,
        travelerCount: _travelerCount,
        totalBudget: budget,
        interests: interests,
        content: fallbackContent,
        createdAt: DateTime.now(),
      );
      final fallbackPlan = TravelPlan(
        destination: basePlan.destination,
        dayCount: basePlan.dayCount,
        travelerCount: basePlan.travelerCount,
        totalBudget: basePlan.totalBudget,
        interests: basePlan.interests,
        hotelName: basePlan.hotelName,
        routeSummary: _compactSummary(fallbackContent),
        dailyPlans: basePlan.dailyPlans,
        budgetBreakdown: basePlan.budgetBreakdown,
      );

      widget.onPlanCreated(fallbackPlan);
      widget.onRecommendationCreated(fallbackRecommendation);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$reason Yerel detaylı öneri oluşturuldu.'),
          duration: const Duration(seconds: 8),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isGenerating = false);
      }
    }
  }

  String _compactSummary(String content) {
    final clean = content
        .replaceAll(RegExp(r'[#*_`]+'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (clean.length <= 420) {
      return clean;
    }

    return '${clean.substring(0, 420)}...';
  }

  String _buildDetailedFallbackRecommendation({
    required TravelPlan plan,
    required int dailyBudget,
    required int perPersonBudget,
    required int perPersonDailyBudget,
  }) {
    final buffer = StringBuffer()
      ..writeln('1. Kısa karar')
      ..writeln(
        '${plan.destination} için ${plan.dayCount} günlük, ${plan.travelerCount} kişilik rota uygulanabilir görünüyor. '
        'Toplam bütçe ${CurrencyFormatter.tryFormat(plan.totalBudget)}, günlük ortalama ${CurrencyFormatter.tryFormat(dailyBudget)} ve kişi başı günlük yaklaşık ${CurrencyFormatter.tryFormat(perPersonDailyBudget)}.',
      )
      ..writeln()
      ..writeln('2. Gün gün rota');

    for (final day in plan.dailyPlans) {
      buffer
        ..writeln(
          'Gün ${day.day}: ${day.title} (${CurrencyFormatter.tryFormat(day.estimatedCost)})',
        )
        ..writeln(day.items.map((item) => '- $item').join('\n'));
    }

    buffer
      ..writeln()
      ..writeln('3. Tarihi ve kültürel duraklar')
      ..writeln(
        _historicalAdviceFor(plan.destination),
      )
      ..writeln()
      ..writeln('4. Bütçe kullanımı')
      ..writeln(
        '- Konaklama: ${CurrencyFormatter.tryFormat(plan.budgetBreakdown.hotel)} (${plan.hotelName})',
      )
      ..writeln(
        '- Ulaşım: ${CurrencyFormatter.tryFormat(plan.budgetBreakdown.transport)}',
      )
      ..writeln(
        '- Yeme içme: ${CurrencyFormatter.tryFormat(plan.budgetBreakdown.food)}',
      )
      ..writeln(
        '- Müze ve aktiviteler: ${CurrencyFormatter.tryFormat(plan.budgetBreakdown.activities)}',
      )
      ..writeln(
        '- Yedek bütçe: ${CurrencyFormatter.tryFormat(plan.budgetBreakdown.reserve)}',
      )
      ..writeln()
      ..writeln('5. Faydalı not')
      ..writeln(
        'Kişi başı toplam bütçe ${CurrencyFormatter.tryFormat(perPersonBudget)}. '
        'Tarihi duraklara giriş ücretleri ve şehir içi ulaşım için aktivite ve ulaşım bütçesini ayrı takip etmek planı daha kontrollü yapar.',
      );

    return buffer.toString().trim();
  }

  String _historicalAdviceFor(String destination) {
    final value = destination
        .toLowerCase()
        .replaceAll('ı', 'i')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c');

    if (value.contains('istanbul')) {
      return 'Ayasofya, Topkapı Sarayı, Yerebatan Sarnıcı ve Süleymaniye Camii aynı gezi içinde güçlü bir tarihi omurga oluşturur.';
    }
    if (value.contains('kapadokya') ||
        value.contains('nevsehir') ||
        value.contains('goreme')) {
      return 'Göreme Açık Hava Müzesi, Uçhisar Kalesi, Kaymaklı Yeraltı Şehri ve Zelve Açık Hava Müzesi bölgenin en değerli kültürel duraklarıdır.';
    }
    if (value.contains('antalya')) {
      return 'Kaleiçi, Hadrian Kapısı, Antalya Müzesi, Aspendos ve Perge Antik Kenti tarih odaklı rota için en güçlü seçeneklerdir.';
    }
    if (value.contains('izmir')) {
      return 'Efes Antik Kenti, Agora Ören Yeri, Saat Kulesi, Kadifekale ve Kemeraltı Çarşısı kültürel rota için öne çıkar.';
    }
    if (value.contains('mugla') ||
        value.contains('bodrum') ||
        value.contains('fethiye')) {
      return 'Bodrum Kalesi, Halikarnas Mozolesi, Kayaköy ve Kaunos Antik Kenti sahil rotasını tarihle birleştirir.';
    }
    if (value.contains('trabzon') || value.contains('rize')) {
      return 'Sümela Manastırı, Trabzon Ayasofya Müzesi, Atatürk Köşkü ve Ortahisar kültür rotasının ana duraklarıdır.';
    }
    if (value.contains('mardin')) {
      return 'Deyrulzafaran Manastırı, Kasımiye Medresesi, Zinciriye Medresesi, Ulu Camii ve Dara Antik Kenti özellikle görülmeli.';
    }

    return 'Kent müzesi, tarihi çarşı, eski şehir merkezi ve yakın arkeolojik alanlar rota içine alınmalı.';
  }

  @override
  Widget build(BuildContext context) {
    final parsedBudget = int.tryParse(
          _budgetController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tatil planı oluştur'),
        actions: const [
          TravelAssistantsMenuButton(),
          SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Form(
            key: _formKey,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 840;

                final form = _PlannerForm(
                  destinationController: _destinationController,
                  budgetController: _budgetController,
                  dayCount: _dayCount,
                  travelerCount: _travelerCount,
                  onDayCountChanged: (value) => setState(() => _dayCount = value),
                  onTravelerCountChanged: (value) =>
                      setState(() => _travelerCount = value),
                  onBudgetChanged: () => setState(() {}),
                );

                final preview = BudgetPreviewCard(
                  budget: parsedBudget,
                  dayCount: _dayCount,
                  travelerCount: _travelerCount,
                );

                return isWide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 7, child: form),
                          const SizedBox(width: 16),
                          Expanded(flex: 4, child: preview),
                        ],
                      )
                    : Column(
                        children: [
                          form,
                          const SizedBox(height: 16),
                          preview,
                        ],
                      );
              },
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'İlgi alanları',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 12),
                  InterestSelector(
                    interests: _interests,
                    selectedInterests: _selectedInterests,
                    onChanged: (interest, selected) {
                      setState(() {
                        if (selected) {
                          _selectedInterests.add(interest);
                        } else {
                          _selectedInterests.remove(interest);
                        }
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _isGenerating ? null : _generatePlan,
            icon: _isGenerating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome_rounded),
            label: Text(
              _isGenerating
                  ? 'AI önerisi hazırlanıyor'
                  : 'AI plan önizlemesini oluştur',
            ),
          ),
        ],
      ),
    );
  }
}

class _PlannerForm extends StatelessWidget {
  const _PlannerForm({
    required this.destinationController,
    required this.budgetController,
    required this.dayCount,
    required this.travelerCount,
    required this.onDayCountChanged,
    required this.onTravelerCountChanged,
    required this.onBudgetChanged,
  });

  final TextEditingController destinationController;
  final TextEditingController budgetController;
  final int dayCount;
  final int travelerCount;
  final ValueChanged<int> onDayCountChanged;
  final ValueChanged<int> onTravelerCountChanged;
  final VoidCallback onBudgetChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Seyahat bilgileri',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: destinationController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Gidilecek yer',
                prefixIcon: Icon(Icons.place_outlined),
              ),
              validator: (value) {
                if ((value ?? '').trim().length < 2) {
                  return 'Bir hedef girin';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: budgetController,
              keyboardType: TextInputType.number,
              onChanged: (_) => onBudgetChanged(),
              decoration: const InputDecoration(
                labelText: 'Toplam bütçe',
                prefixIcon: Icon(Icons.payments_outlined),
                suffixText: 'TL',
              ),
              validator: (value) {
                final parsed = int.tryParse(
                  (value ?? '').replaceAll(RegExp(r'[^0-9]'), ''),
                );
                if (parsed == null || parsed < 1000) {
                  return 'En az 1000 TL girin';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            _StepperRow(
              icon: Icons.calendar_month_outlined,
              label: 'Gün',
              value: dayCount,
              min: 1,
              max: 14,
              onChanged: onDayCountChanged,
            ),
            const SizedBox(height: 10),
            _StepperRow(
              icon: Icons.group_outlined,
              label: 'Kişi',
              value: travelerCount,
              min: 1,
              max: 8,
              onChanged: onTravelerCountChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: const BorderRadius.all(Radius.circular(8)),
        color: AppColors.paper,
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.teal),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            tooltip: '$label azalt',
            onPressed: value <= min ? null : () => onChanged(value - 1),
            icon: const Icon(Icons.remove_rounded),
          ),
          SizedBox(
            width: 34,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(
            tooltip: '$label artır',
            onPressed: value >= max ? null : () => onChanged(value + 1),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}
