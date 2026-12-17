import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gezi_cuzdani/features/chatbot/data/travel_chat_api.dart';
import 'package:gezi_cuzdani/features/chatbot/domain/chatbot_kind.dart';
import 'package:gezi_cuzdani/features/chatbot/presentation/widgets/travel_chatbot_sheet.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const routes = {
    ChatbotKind.level1Basit: 'simple',
    ChatbotKind.level2Rag: 'rag',
    ChatbotKind.level3Agent: 'agent',
  };

  for (final entry in routes.entries) {
    testWidgets('${entry.value} mesajı doğru adrese gider ve yanıt görünür', (
      tester,
    ) async {
      final requests = <http.Request>[];
      final api = TravelChatApi(
        baseUrl: 'http://localhost:8787',
        client: MockClient((request) async {
          requests.add(request);
          return http.Response.bytes(
            utf8.encode(jsonEncode({'ok': true, 'reply': 'İzmir önerisi'})),
            200,
          );
        }),
      );
      addTearDown(api.close);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TravelChatbotSheet(kind: entry.key, api: api),
          ),
        ),
      );
      expect(find.text(entry.key.title), findsOneWidget);
      await tester.enterText(find.byType(TextField), '  İzmir  ');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      final request = requests.single;
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/${entry.value}');
      expect(jsonDecode(utf8.decode(request.bodyBytes)), {
        'message': 'İzmir',
        if (entry.key == ChatbotKind.level2Rag) 'gelismis': false,
      });
      expect(find.text('İzmir önerisi'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Devam');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();
      final second = jsonDecode(utf8.decode(requests.last.bodyBytes));
      if (entry.key == ChatbotKind.level1Basit) {
        expect(second['history'], [
          {'role': 'user', 'content': 'İzmir'},
          {'role': 'assistant', 'content': 'İzmir önerisi'},
        ]);
      } else {
        expect(second.containsKey('history'), isFalse);
      }
    });
  }
}
