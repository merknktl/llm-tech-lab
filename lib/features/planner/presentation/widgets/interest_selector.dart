import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class InterestSelector extends StatelessWidget {
  const InterestSelector({
    super.key,
    required this.interests,
    required this.selectedInterests,
    required this.onChanged,
  });

  final List<String> interests;
  final Set<String> selectedInterests;
  final void Function(String interest, bool selected) onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: interests.map((interest) {
        final selected = selectedInterests.contains(interest);

        return FilterChip(
          selected: selected,
          label: Text(interest),
          avatar: Icon(
            _iconFor(interest),
            size: 18,
            color: selected ? AppColors.ink : AppColors.slate,
          ),
          onSelected: (value) => onChanged(interest, value),
          selectedColor: AppColors.mint.withValues(alpha: .72),
          checkmarkColor: AppColors.ink,
          shape: RoundedRectangleBorder(
            borderRadius: const BorderRadius.all(Radius.circular(8)),
            side: BorderSide(
              color: selected ? AppColors.teal : AppColors.border,
            ),
          ),
        );
      }).toList(),
    );
  }

  IconData _iconFor(String interest) {
    return switch (interest) {
      'Doğa' => Icons.terrain_rounded,
      'Tarih' => Icons.museum_outlined,
      'Deniz' => Icons.waves_rounded,
      'Lezzet' => Icons.restaurant_rounded,
      'Aile' => Icons.family_restroom_rounded,
      'Lüks' => Icons.diamond_outlined,
      _ => Icons.interests_rounded,
    };
  }
}
