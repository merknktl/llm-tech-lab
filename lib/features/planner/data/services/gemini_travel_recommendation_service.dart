import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../chatbot/travel_chat_config.dart';

class GeminiTravelRecommendationService {
  const GeminiTravelRecommendationService({
    http.Client? client,
    String? baseUrl,
  })  : _client = client,
        _baseUrl = baseUrl;

  final http.Client? _client;
  final String? _baseUrl;

  Future<String> createRecommendation({
    required String destination,
    required int dayCount,
    required int travelerCount,
    required int totalBudget,
    required int dailyBudget,
    required int perPersonBudget,
    required int perPersonDailyBudget,
    required int accommodationBudget,
    required int transportBudget,
    required int foodBudget,
    required int activityBudget,
    required int reserveBudget,
    required List<String> interests,
  }) async {
    final client = _client ?? http.Client();
    final prompt = _prompt(
      destination: destination,
      dayCount: dayCount,
      travelerCount: travelerCount,
      totalBudget: totalBudget,
      dailyBudget: dailyBudget,
      perPersonBudget: perPersonBudget,
      perPersonDailyBudget: perPersonDailyBudget,
      accommodationBudget: accommodationBudget,
      transportBudget: transportBudget,
      foodBudget: foodBudget,
      activityBudget: activityBudget,
      reserveBudget: reserveBudget,
      interests: interests,
    );

    try {
      final base = (_baseUrl ?? travelChatbotBaseUrl()).replaceAll(
        RegExp(r'/+$'),
        '',
      );
      final response = await client
          .post(
            Uri.parse('$base/api/v1/gemini/recommend'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'prompt': prompt}),
          )
          .timeout(const Duration(seconds: 70));

      Map<String, dynamic> data;
      try {
        data = jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {
        throw GeminiRecommendationException(
          'Gemini sunucu yanıtı okunamadı (${response.statusCode}).',
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final err = data['error'] as String?;
        throw GeminiRecommendationException(
          err?.isNotEmpty == true
              ? err!
              : 'Gemini sunucu hatası (${response.statusCode}).',
        );
      }

      if (data['ok'] != true) {
        final err = data['error'] as String?;
        throw GeminiRecommendationException(
          err?.isNotEmpty == true
              ? err!
              : 'Gemini önerisi oluşturulamadı.',
        );
      }

      final text = (data['text'] as String?)?.trim();
      if (text == null || text.isEmpty) {
        throw const GeminiRecommendationException(
          'Gemini boş öneri döndürdü.',
        );
      }

      return text;
    } on GeminiRecommendationException {
      rethrow;
    } catch (e) {
      throw GeminiRecommendationException(
        'Chat API\'ye bağlanılamadı ($e). '
        'Terminalde python integration_api/mobile_chat_api.py çalışıyor mu?',
      );
    } finally {
      if (_client == null) {
        client.close();
      }
    }
  }

  String _prompt({
    required String destination,
    required int dayCount,
    required int travelerCount,
    required int totalBudget,
    required int dailyBudget,
    required int perPersonBudget,
    required int perPersonDailyBudget,
    required int accommodationBudget,
    required int transportBudget,
    required int foodBudget,
    required int activityBudget,
    required int reserveBudget,
    required List<String> interests,
  }) {
    final interestText = interests.isEmpty ? 'Genel gezi' : interests.join(', ');

    return '''
Gezi Cüzdanı adlı Türkiye içi seyahat bütçe uygulaması için kişiye özel, gerçekçi ve faydalı bir AI gezi önerisi üret.

Kullanıcı bilgileri:
- Gidilecek yer: $destination, Türkiye
- Süre: $dayCount gün
- Kişi sayısı: $travelerCount
- Toplam bütçe: $totalBudget TL
- Bütçe önizlemesi / günlük toplam: $dailyBudget TL
- Bütçe önizlemesi / kişi başı toplam: $perPersonBudget TL
- Bütçe önizlemesi / kişi başı günlük: $perPersonDailyBudget TL
- İlgi alanları: $interestText

Karar destek bütçe dağılımı:
- Konaklama: $accommodationBudget TL
- Ulaşım: $transportBudget TL
- Yeme içme: $foodBudget TL
- Müze, etkinlik ve aktiviteler: $activityBudget TL
- Yedek bütçe: $reserveBudget TL

Yanıt kuralları:
- Sadece Türkiye içi öneri ver.
- Gidilecek yer adına göre gerçek ve bilinen tarihi/kültürel yerleri özellikle öner. Örneğin kullanıcı İstanbul yazdıysa İstanbul'a ait yerler, Kapadokya yazdıysa Kapadokya çevresindeki yerler yaz.
- Hazır şablon gibi yazma; kullanıcının bütçesine, gün sayısına, kişi sayısına ve ilgi alanlarına göre seçim yap.
- Günlük rota önerisini gün gün yaz.
- Her gün için 2-4 nokta öner ve tarihi yerlerin neden uygun olduğunu 1 kısa cümleyle açıkla.
- Bütçe yetersizse bunu nazikçe söyle ve daha ekonomik alternatif ver.
- Otel adı uydurma; konaklama tipi öner.

Yanıt Türkçe olsun ve şu başlıkları kullan:
1. Kısa karar
2. Gün gün rota
3. Tarihi ve kültürel duraklar
4. Bütçe kullanımı
5. Faydalı not

Somut, kullanıcıya doğrudan yardımcı olan, orta uzunlukta bir cevap yaz.
''';
  }
}

class GeminiRecommendationException implements Exception {
  const GeminiRecommendationException(this.message);

  final String message;

  @override
  String toString() => message;
}
