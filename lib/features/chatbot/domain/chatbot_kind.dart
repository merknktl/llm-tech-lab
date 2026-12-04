import 'package:flutter/material.dart';

/// text.md üç seviyesi — klasör yapısı korunur; Flutter yalın etiket.
enum ChatbotKind {
  level1Basit,
  level2Rag,
  level3Agent,
}

extension ChatbotKindX on ChatbotKind {
  String get shortLabel => switch (this) {
        ChatbotKind.level1Basit => '1',
        ChatbotKind.level2Rag => '2',
        ChatbotKind.level3Agent => '3',
      };

  String get title => switch (this) {
        ChatbotKind.level1Basit => 'Seviye 1 · Basit',
        ChatbotKind.level2Rag => 'Seviye 2 · RAG',
        ChatbotKind.level3Agent => 'Seviye 3 · Ajan',
      };

  String get description => switch (this) {
        ChatbotKind.level1Basit =>
          'HF veri + anahtar kelime bağlamı (vektör/tool yok).',
        ChatbotKind.level2Rag =>
          'Chroma vektör araması + LLM (text.md seviye 2).',
        ChatbotKind.level3Agent =>
          'ReAct ajan + canlı araçlar (hava, bütçe, etkinlik…).',
      };

  IconData get icon => switch (this) {
        ChatbotKind.level1Basit => Icons.chat_bubble_outline_rounded,
        ChatbotKind.level2Rag => Icons.manage_search_rounded,
        ChatbotKind.level3Agent => Icons.smart_toy_outlined,
      };

  /// API kökünden sonra yol segmenti (/api/v1/…).
  String get apiSegment => switch (this) {
        ChatbotKind.level1Basit => 'simple',
        ChatbotKind.level2Rag => 'rag',
        ChatbotKind.level3Agent => 'agent',
      };
}
