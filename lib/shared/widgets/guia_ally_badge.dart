import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_typography.dart';

/// Identifies club members to stores without revealing a buyer's identity or balance.
class GuiaAllyBadge extends StatelessWidget {
  const GuiaAllyBadge({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
      decoration: BoxDecoration(
          color: AppColors.celesteMuted,
          border: Border.all(color: AppColors.celeste),
          borderRadius: BorderRadius.circular(16)),
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text.rich(
              const TextSpan(children: [
                WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Icon(AppIcons.ally,
                        size: 18, color: AppColors.celesteInk)),
                TextSpan(text: '  Aliado GUIA')
              ]),
              style:
                  AppTypography.label.copyWith(color: AppColors.celesteInk))));
}
