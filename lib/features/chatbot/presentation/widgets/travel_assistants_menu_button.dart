import 'package:flutter/material.dart';

import '../../domain/chatbot_kind.dart';
import 'travel_chatbot_sheet.dart';

/// Panel / Planla başlığına “yardım chatbotları” menüsü.
class TravelAssistantsMenuButton extends StatelessWidget {
  const TravelAssistantsMenuButton({super.key});

  static List<PopupMenuEntry<ChatbotKind>> popupItems() =>
      ChatbotKind.values
          .map(
            (k) => PopupMenuItem<ChatbotKind>(
                  value: k,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(k.icon),
                    title: Text(k.title),
                    subtitle: Text(
                      k.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
          )
          .toList();

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<ChatbotKind>(
      tooltip: 'Yardım chatbotları',
      icon: const Icon(Icons.support_agent_rounded),
      position: PopupMenuPosition.under,
      itemBuilder: (context) => popupItems(),
      onSelected: (k) => TravelChatbotSheet.show(context, kind: k),
    );
  }
}
