import '../../domain/entities/travel_plan.dart';
import '../../domain/repositories/travel_plan_repository.dart';

class MockTravelPlanRepository implements TravelPlanRepository {
  const MockTravelPlanRepository();

  @override
  TravelPlan createPreviewPlan({
    required String destination,
    required int dayCount,
    required int travelerCount,
    required int totalBudget,
    required List<String> interests,
  }) {
    final safeDayCount = dayCount.clamp(1, 14).toInt();
    final safeTravelerCount = travelerCount.clamp(1, 8).toInt();
    final cleanDestination =
        destination.trim().isEmpty ? 'Kapadokya' : destination.trim();
    final profile = _profileFor(cleanDestination);
    final breakdown = _budgetFor(
      totalBudget: totalBudget,
      destination: cleanDestination,
      interests: interests,
    );
    final dailyBudget = (totalBudget / safeDayCount).round();

    return TravelPlan(
      destination: cleanDestination,
      dayCount: safeDayCount,
      travelerCount: safeTravelerCount,
      totalBudget: totalBudget,
      interests: interests,
      hotelName: _hotelFor(profile, interests, totalBudget),
      routeSummary: _routeSummaryFor(cleanDestination, profile, interests),
      budgetBreakdown: breakdown,
      dailyPlans: List.generate(
        safeDayCount,
        (index) {
          final flow = _flowForDay(index, cleanDestination, profile, interests);

          return DailyPlan(
            day: index + 1,
            title: flow.title,
            estimatedCost: _dailyCostFor(index, dailyBudget),
            items: flow.items,
          );
        },
      ),
    );
  }

  BudgetBreakdown _budgetFor({
    required int totalBudget,
    required String destination,
    required List<String> interests,
  }) {
    final normalized = _normalize(destination);
    var hotelRatio = .36;
    var transportRatio = .18;
    var foodRatio = .20;
    var activitiesRatio = .16;

    if (_containsAny(normalized, ['istanbul'])) {
      hotelRatio = .34;
      transportRatio = .22;
      activitiesRatio = .18;
    } else if (_containsAny(normalized, ['antalya', 'mugla', 'bodrum', 'fethiye'])) {
      hotelRatio = .42;
      transportRatio = .14;
      activitiesRatio = .15;
    } else if (_containsAny(normalized, ['kapadokya', 'nevsehir', 'urgup', 'goreme'])) {
      hotelRatio = .35;
      transportRatio = .16;
      activitiesRatio = .22;
    } else if (_containsAny(normalized, ['trabzon', 'rize'])) {
      hotelRatio = .32;
      transportRatio = .24;
      activitiesRatio = .15;
    } else if (_containsAny(normalized, ['mardin', 'sanliurfa', 'urfa'])) {
      hotelRatio = .31;
      transportRatio = .20;
      foodRatio = .23;
      activitiesRatio = .17;
    }

    if (interests.contains('Lüks')) {
      hotelRatio += .08;
      foodRatio += .03;
      activitiesRatio -= .04;
    }
    if (interests.contains('Lezzet')) {
      foodRatio += .04;
      hotelRatio -= .02;
    }
    if (interests.contains('Tarih')) {
      activitiesRatio += .03;
      hotelRatio -= .01;
    }

    final spendRatio = hotelRatio + transportRatio + foodRatio + activitiesRatio;
    if (spendRatio > .92) {
      final scale = .92 / spendRatio;
      hotelRatio *= scale;
      transportRatio *= scale;
      foodRatio *= scale;
      activitiesRatio *= scale;
    }

    final hotel = (totalBudget * hotelRatio).round();
    final transport = (totalBudget * transportRatio).round();
    final food = (totalBudget * foodRatio).round();
    final activities = (totalBudget * activitiesRatio).round();
    final reserve = totalBudget - hotel - transport - food - activities;

    return BudgetBreakdown(
      hotel: hotel,
      transport: transport,
      food: food,
      activities: activities,
      reserve: reserve.clamp(0, totalBudget).toInt(),
    );
  }

  String _hotelFor(
    _DestinationProfile profile,
    List<String> interests,
    int totalBudget,
  ) {
    if (interests.contains('Lüks') && totalBudget >= 45000) {
      return profile.luxuryStay;
    }
    if (interests.contains('Aile')) {
      return profile.familyStay;
    }
    if (interests.contains('Doğa')) {
      return profile.natureStay;
    }
    if (interests.contains('Tarih')) {
      return profile.historyStay;
    }
    return profile.defaultStay;
  }

  String _routeSummaryFor(
    String destination,
    _DestinationProfile profile,
    List<String> interests,
  ) {
    final focus = interests.isEmpty
        ? 'şehir keşfi'
        : interests.take(2).join(' ve ').toLowerCase();

    return '$destination için $focus odaklı rota; ${profile.historySpots.take(2).join(', ')} ve ${profile.signatureArea} çevresini kapsar.';
  }

  _DailyFlow _flowForDay(
    int index,
    String destination,
    _DestinationProfile profile,
    List<String> interests,
  ) {
    final dayType = index % 4;

    if (index == 0) {
      return _DailyFlow(
        title: '$destination varış ve merkez keşfi',
        items: [
          '${profile.signatureArea} çevresinde yürüyüş',
          profile.flavorSpots.first,
          profile.viewpoint,
        ],
      );
    }

    if (dayType == 1) {
      return _DailyFlow(
        title: 'Tarihi ve kültürel rota',
        items: _pick(profile.historySpots, index),
      );
    }

    if (dayType == 2 &&
        interests.contains('Deniz') &&
        profile.seaSpots.isNotEmpty) {
      return _DailyFlow(
        title: 'Sahil ve deniz molası',
        items: _pick(profile.seaSpots, index),
      );
    }

    if (dayType == 3 && interests.contains('Lezzet')) {
      return _DailyFlow(
        title: 'Yerel lezzet ve mahalle keşfi',
        items: _pick(profile.flavorSpots, index),
      );
    }

    if (dayType == 2 || interests.contains('Doğa')) {
      return _DailyFlow(
        title: 'Doğa ve manzara günü',
        items: _pick(profile.natureSpots, index),
      );
    }

    return _DailyFlow(
      title: 'Serbest keşif ve alternatif duraklar',
      items: _pick(profile.generalSpots, index),
    );
  }

  int _dailyCostFor(int index, int dailyBudget) {
    final multipliers = [1.0, 1.15, .9, 1.08];
    return (dailyBudget * multipliers[index % multipliers.length]).round();
  }

  List<String> _pick(List<String> source, int index) {
    if (source.length <= 3) {
      return source;
    }

    return List.generate(3, (offset) => source[(index + offset) % source.length]);
  }

  _DestinationProfile _profileFor(String destination) {
    final normalized = _normalize(destination);

    if (_containsAny(normalized, ['istanbul'])) {
      return const _DestinationProfile(
        signatureArea: 'Sultanahmet ve Tarihi Yarımada',
        defaultStay: 'Sultanahmet merkezi otel',
        historyStay: 'Tarihi Yarımada butik oteli',
        natureStay: 'Boğaz hattı manzaralı otel',
        familyStay: 'Taksim bağlantılı aile oteli',
        luxuryStay: 'Boğaz manzaralı premium otel',
        historySpots: [
          'Ayasofya Camii',
          'Topkapı Sarayı',
          'Yerebatan Sarnıcı',
          'Süleymaniye Camii',
          'Galata Kulesi',
        ],
        natureSpots: [
          'Gülhane Parkı',
          'Emirgan Korusu',
          'Pierre Loti Tepesi',
        ],
        seaSpots: [
          'Ortaköy sahili',
          'Kadıköy Moda sahili',
          'Boğaz vapur hattı',
        ],
        flavorSpots: [
          'Karaköy kahvaltı durakları',
          'Kadıköy çarşı lezzetleri',
          'Eminönü balık ekmek molası',
        ],
        generalSpots: [
          'Kapalıçarşı',
          'Balat sokakları',
          'İstiklal Caddesi',
        ],
        viewpoint: 'Galata ve Haliç manzara noktası',
      );
    }

    if (_containsAny(normalized, ['antalya'])) {
      return const _DestinationProfile(
        signatureArea: 'Kaleiçi',
        defaultStay: 'Kaleiçi merkezi pansiyon',
        historyStay: 'Kaleiçi taş konak oteli',
        natureStay: 'Konyaaltı çevresi butik otel',
        familyStay: 'Lara aile oteli',
        luxuryStay: 'Lara resort oteli',
        historySpots: [
          'Kaleiçi',
          'Hadrian Kapısı',
          'Antalya Müzesi',
          'Aspendos Antik Tiyatrosu',
          'Perge Antik Kenti',
        ],
        natureSpots: [
          'Düden Şelalesi',
          'Kurşunlu Şelalesi',
          'Tünektepe manzarası',
        ],
        seaSpots: [
          'Konyaaltı Plajı',
          'Lara Plajı',
          'Kaleiçi Yat Limanı',
        ],
        flavorSpots: [
          'Kaleiçi piyaz durakları',
          'Yanık dondurma molası',
          'Sahil balık restoranları',
        ],
        generalSpots: [
          'Kaleiçi sokakları',
          'Işıklar Caddesi',
          'Yat Limanı',
        ],
        viewpoint: 'Tünektepe gün batımı',
      );
    }

    if (_containsAny(normalized, ['kapadokya', 'nevsehir', 'urgup', 'goreme'])) {
      return const _DestinationProfile(
        signatureArea: 'Göreme',
        defaultStay: 'Göreme mağara oteli',
        historyStay: 'Ürgüp taş konak',
        natureStay: 'Uçhisar manzara oteli',
        familyStay: 'Avanos aile pansiyonu',
        luxuryStay: 'Uçhisar premium mağara oteli',
        historySpots: [
          'Göreme Açık Hava Müzesi',
          'Kaymaklı Yeraltı Şehri',
          'Uçhisar Kalesi',
          'Zelve Açık Hava Müzesi',
          'Çavuşin Köyü',
        ],
        natureSpots: [
          'Paşabağ Vadisi',
          'Güvercinlik Vadisi',
          'Aşk Vadisi',
        ],
        seaSpots: [],
        flavorSpots: [
          'Avanos testi kebabı',
          'Ürgüp şarap evi alternatifi',
          'Göreme yerel kahvaltı',
        ],
        generalSpots: [
          'Avanos çömlek atölyeleri',
          'Ortahisar sokakları',
          'Ürgüp merkezi',
        ],
        viewpoint: 'Uçhisar gün batımı noktası',
      );
    }

    if (_containsAny(normalized, ['izmir', 'cesme', 'alacati'])) {
      return const _DestinationProfile(
        signatureArea: 'Kemeraltı ve Kordon',
        defaultStay: 'Alsancak merkezi otel',
        historyStay: 'Konak çevresi butik otel',
        natureStay: 'Urla bağ rotası konaklama',
        familyStay: 'Karşıyaka aile oteli',
        luxuryStay: 'Çeşme premium otel',
        historySpots: [
          'Efes Antik Kenti',
          'Agora Ören Yeri',
          'Saat Kulesi',
          'Kadifekale',
          'Kemeraltı Çarşısı',
        ],
        natureSpots: [
          'Urla bağ rotası',
          'İnciraltı Kent Ormanı',
          'Karagöl Tabiat Parkı',
        ],
        seaSpots: [
          'Kordon yürüyüşü',
          'Çeşme Ilıca Plajı',
          'Alaçatı sahil rotası',
        ],
        flavorSpots: [
          'Kemeraltı boyoz durağı',
          'Alsancak kumru molası',
          'Urla yerel restoranları',
        ],
        generalSpots: [
          'Kordon',
          'Alsancak sokakları',
          'Tarihi Asansör',
        ],
        viewpoint: 'Tarihi Asansör manzarası',
      );
    }

    if (_containsAny(normalized, ['mugla', 'bodrum', 'fethiye', 'marmaris'])) {
      return const _DestinationProfile(
        signatureArea: 'sahil ve marina hattı',
        defaultStay: 'Merkez sahil oteli',
        historyStay: 'Bodrum merkez butik otel',
        natureStay: 'Fethiye doğa pansiyonu',
        familyStay: 'Marmaris aile apartı',
        luxuryStay: 'Bodrum premium resort',
        historySpots: [
          'Bodrum Kalesi',
          'Halikarnas Mozolesi',
          'Kayaköy',
          'Kaunos Antik Kenti',
          'Marmaris Kalesi',
        ],
        natureSpots: [
          'Saklıkent Kanyonu',
          'Kelebekler Vadisi',
          'Akyaka Azmak Nehri',
        ],
        seaSpots: [
          'Ölüdeniz',
          'İçmeler Plajı',
          'Bitez sahili',
        ],
        flavorSpots: [
          'Akyaka balık restoranları',
          'Bodrum mandalina lezzetleri',
          'Fethiye pazar kahvaltısı',
        ],
        generalSpots: [
          'Bodrum Marina',
          'Marmaris çarşısı',
          'Fethiye merkez',
        ],
        viewpoint: 'Ölüdeniz seyir noktası',
      );
    }

    if (_containsAny(normalized, ['trabzon', 'rize'])) {
      return const _DestinationProfile(
        signatureArea: 'Uzungöl ve yayla hattı',
        defaultStay: 'Trabzon merkez otel',
        historyStay: 'Ortahisar çevresi otel',
        natureStay: 'Uzungöl bungalov',
        familyStay: 'Merkez aile oteli',
        luxuryStay: 'Karadeniz manzaralı premium otel',
        historySpots: [
          'Sümela Manastırı',
          'Ayasofya Müzesi',
          'Atatürk Köşkü',
          'Ortahisar',
          'Kızlar Manastırı',
        ],
        natureSpots: [
          'Uzungöl',
          'Sera Gölü',
          'Ayder Yaylası',
        ],
        seaSpots: [
          'Ganita sahili',
          'Akçaabat sahil hattı',
          'Rize sahil yolu',
        ],
        flavorSpots: [
          'Akçaabat köftesi',
          'Kuymak kahvaltısı',
          'Rize çay molası',
        ],
        generalSpots: [
          'Trabzon Meydan',
          'Boztepe',
          'Bedesten',
        ],
        viewpoint: 'Boztepe şehir manzarası',
      );
    }

    if (_containsAny(normalized, ['mardin'])) {
      return const _DestinationProfile(
        signatureArea: 'Eski Mardin',
        defaultStay: 'Eski Mardin taş konak',
        historyStay: 'Artuklu tarihi konak',
        natureStay: 'Mezopotamya manzaralı konak',
        familyStay: 'Merkez aile konağı',
        luxuryStay: 'Restorasyonlu premium taş otel',
        historySpots: [
          'Deyrulzafaran Manastırı',
          'Kasımiye Medresesi',
          'Zinciriye Medresesi',
          'Mardin Ulu Camii',
          'Dara Antik Kenti',
        ],
        natureSpots: [
          'Mezopotamya Ovası seyir noktası',
          'Beyazsu',
          'Savur çevresi',
        ],
        seaSpots: [],
        flavorSpots: [
          'Kaburga dolması restoranı',
          'Süryani çöreği molası',
          'Eski Mardin kahve durağı',
        ],
        generalSpots: [
          'Eski Mardin sokakları',
          'Revaklı Çarşı',
          'Şehidiye Medresesi',
        ],
        viewpoint: 'Mezopotamya Ovası gün batımı',
      );
    }

    return const _DestinationProfile(
      signatureArea: 'şehir merkezi',
      defaultStay: 'Merkezi ekonomik otel',
      historyStay: 'Tarihi merkeze yakın butik otel',
      natureStay: 'Manzaralı butik konaklama',
      familyStay: 'Aile dostu apart otel',
      luxuryStay: 'Premium şehir oteli',
      historySpots: [
        'Kent müzesi',
        'Tarihi çarşı',
        'Eski şehir merkezi',
      ],
      natureSpots: [
        'Şehir parkı',
        'Seyir tepesi',
        'Yakın doğa rotası',
      ],
      seaSpots: [],
      flavorSpots: [
        'Yerel kahvaltı durağı',
        'Yöresel restoran',
        'Merkez kafe molası',
      ],
      generalSpots: [
        'Şehir merkezi yürüyüşü',
        'Alışveriş çarşısı',
        'Akşam meydan rotası',
      ],
      viewpoint: 'şehir seyir noktası',
    );
  }

  String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll('ı', 'i')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c');
  }

  bool _containsAny(String value, List<String> needles) {
    return needles.any((needle) => value.contains(needle));
  }
}

class _DailyFlow {
  const _DailyFlow({
    required this.title,
    required this.items,
  });

  final String title;
  final List<String> items;
}

class _DestinationProfile {
  const _DestinationProfile({
    required this.signatureArea,
    required this.defaultStay,
    required this.historyStay,
    required this.natureStay,
    required this.familyStay,
    required this.luxuryStay,
    required this.historySpots,
    required this.natureSpots,
    required this.seaSpots,
    required this.flavorSpots,
    required this.generalSpots,
    required this.viewpoint,
  });

  final String signatureArea;
  final String defaultStay;
  final String historyStay;
  final String natureStay;
  final String familyStay;
  final String luxuryStay;
  final List<String> historySpots;
  final List<String> natureSpots;
  final List<String> seaSpots;
  final List<String> flavorSpots;
  final List<String> generalSpots;
  final String viewpoint;
}
