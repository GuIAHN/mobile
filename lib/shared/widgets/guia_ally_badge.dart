import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Identifies club members to stores without revealing a buyer's identity or balance.
class GuiaAllyBadge extends StatelessWidget {
  const GuiaAllyBadge({super.key});

  static const Color _amberStart = Color(0xFFFFF7E0);
  static const Color _amberEnd = Color(0xFFFFE4A3);
  static const Color _amberBorder = Color(0xFFD97706);

  @override
  Widget build(BuildContext context) => DecoratedBox(
      decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_amberStart, _amberEnd]),
          border: Border.all(color: _amberBorder),
          borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1FD97706), blurRadius: 6, offset: Offset(0, 2))
          ]),
      child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: 6),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(AppIcons.ally,
                size: AppIconSize.inline, color: AppColors.warningInk),
            const SizedBox(width: 6),
            Flexible(
                child: Text('Aliado GUIA',
                    style: AppTypography.label.copyWith(
                        color: AppColors.warningInk,
                        fontWeight: FontWeight.w700)))
          ])));
}
