import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../domain/chatbot_kind.dart';
import '../travel_chat_config.dart';

class TravelChatApiException implements Exception {
  TravelChatApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'TravelChatApiException($statusCode): $message';
}

class TravelChatApi {
  TravelChatApi({String? baseUrl, http.Client? client})
      : _baseUri = Uri.parse(baseUrl ?? travelChatbotBaseUrl()),
        _client = client ?? http.Client();

  final Uri _baseUri;
  final http.Client _client;

  void close() => _client.close();

  Future<String> chat(
    ChatbotKind kind,
    String message, {
    List<Map<String, String>> simpleHistory = const [],
  }) async {
    final path = '/api/v1/${kind.apiSegment}';
    final uri = _baseUri.replace(path: path);

    final Map<String, dynamic> body = {'message': message};
    if (kind == ChatbotKind.level1Basit && simpleHistory.isNotEmpty) {
      body['history'] = simpleHistory;
    }
    // Seviye 2 RAG: vektör arama + LLM (Chroma query). Hibrit/BM25 için API'de
    // gelismis: true gerekir; tam koleksiyon get() bazı Chroma sürümlerinde kırılabiliyor.
    if (kind == ChatbotKind.level2Rag) {
      body['gelismis'] = false;
    }

    late http.Response res;
    try {
      res = await _client.post(
        uri,
        headers: {'Content-Type': 'application/json; charset=utf-8'},
        body: jsonEncode(body),
      );
    } catch (e) {
      final origin = _baseUri.origin;
      final hints = StringBuffer()
        ..writeln('Hedef (kök): $origin')
        ..writeln('1) Bilgisayarda API açık mı? Proje kökünde:')
        ..writeln('   python integration_api\\mobile_chat_api.py')
        ..writeln('2) Tarayıcıda test: $origin/health');
      if (kIsWeb) {
        hints.writeln(
          '3) Web (Chrome): API ve Flutter aynı PC’de olmalı; güvenlik duvarı Python’a 8787 izni vermeli.',
        );
      } else {
        hints.writeln(
          '3) Gerçek telefonda: PC IP ile çalıştırın, örn:\n'
          '   flutter run --dart-define=TRAVEL_CHAT_API_URL=http://192.168.x.x:8787\n'
          '   veya USB ile: adb reverse tcp:8787 tcp:8787',
        );
      }
      throw TravelChatApiException(
        'Sunucuya bağlanılamadı.\n$hints\n($e)',
      );
    }

    Map<String, dynamic> json;
    try {
      json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw TravelChatApiException(
        'Geçersiz yanıt: ${utf8.decode(res.bodyBytes)}',
        statusCode: res.statusCode,
      );
    }

    if (json['ok'] != true) {
      final err = json['error']?.toString() ?? 'Bilinmeyen hata';
      throw TravelChatApiException(err, statusCode: res.statusCode);
    }

    final reply = json['reply']?.toString().trim();
    if (reply == null || reply.isEmpty) {
      throw TravelChatApiException('Boş yanıt döndü', statusCode: res.statusCode);
    }
    return reply;
  }
}
