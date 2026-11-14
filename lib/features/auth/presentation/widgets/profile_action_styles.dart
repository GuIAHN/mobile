import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

ButtonStyle get profilePrimaryActionStyle => ElevatedButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      textStyle: AppTypography.h1.copyWith(color: AppColors.surface),
    );
ButtonStyle get profileTextActionStyle => TextButton.styleFrom(
      minimumSize: const Size(48, 48),
      foregroundColor: AppColors.textPrimary,
      textStyle: AppTypography.title,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    );
