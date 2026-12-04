import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/chatbot_kind.dart';

/// text.md üç seviyesi: sağ kenarda dikey kısayol düğmeleri (mevcut sayfa yerleşimini değiştirmez).
class ChatbotEdgeRail extends StatelessWidget {
  const ChatbotEdgeRail({super.key, required this.onSelect});

  final ValueChanged<ChatbotKind> onSelect;

  @override
  Widget build(BuildContext context) {
    const kinds = ChatbotKind.values;

    return Material(
      elevation: 3,
      borderRadius: BorderRadius.circular(14),
      color: AppColors.paper.withValues(alpha: .92),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < kinds.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              Tooltip(
                message: kinds[i].title,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onSelect(kinds[i]),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.mint.withValues(alpha: .45)),
                      color: AppColors.mint.withValues(alpha: .12),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(kinds[i].icon, size: 18, color: AppColors.teal),
                        Text(
                          kinds[i].shortLabel,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                                fontSize: 11,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
