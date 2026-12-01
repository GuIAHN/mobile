import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/search_request_radius.dart';

/// All radius controls share the publication controller, including validation.
class RequestRadiusField extends StatelessWidget {
  const RequestRadiusField(
      {super.key, required this.controller, this.compact = false});

  final TextEditingController controller;
  final bool compact;

  void _setRadius(int value) {
    final text = value
        .clamp(SearchRequestRadius.minKm, SearchRequestRadius.maxKm)
        .toString();
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          final radius = SearchRequestRadius.parse(value.text);
          final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
          final decrease = _stepButton(
            label: 'Reducir radio en 1 kilómetro',
            icon: AppIcons.decrease,
            onPressed: radius == null || radius <= SearchRequestRadius.minKm
                ? null
                : () => _setRadius(radius - 1),
          );
          final increase = _stepButton(
            label: 'Ampliar radio en 1 kilómetro',
            icon: AppIcons.increase,
            onPressed: radius == null || radius >= SearchRequestRadius.maxKm
                ? null
                : () => _setRadius(radius + 1),
          );
          final input = Semantics(
            label: 'Radio de búsqueda en kilómetros',
            child: TextFormField(
              key: const Key('request-radius'),
              controller: controller,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (value) =>
                  SearchRequestRadius.parse(value ?? '') == null
                      ? 'Ingresa un número entero entre 5 y 2000 km.'
                      : null,
              style: AppTypography.body.copyWith(
                  fontSize: compact ? 20 : 16, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                constraints: const BoxConstraints(minHeight: 48),
                suffixText: 'km',
                suffixStyle: AppTypography.body,
                hintText: '5–2000',
                errorMaxLines: 8,
                errorStyle:
                    AppTypography.meta.copyWith(color: AppColors.errorInk),
                filled: true,
                fillColor: AppColors.surface,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: compact
                      ? BorderSide.none
                      : const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                      color: AppColors.borderFocus, width: 1.5),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.errorInk),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                      const BorderSide(color: AppColors.errorInk, width: 1.5),
                ),
              ),
            ),
          );
          final slider = SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: AppColors.border,
              thumbColor: AppColors.primary,
              overlayColor: AppColors.primary.withValues(alpha: .1),
              showValueIndicator: ShowValueIndicator.never,
            ),
            child: Slider(
              key: const Key('request-radius-slider'),
              min: SearchRequestRadius.minKm.toDouble(),
              max: SearchRequestRadius.maxKm.toDouble(),
              value: (radius ?? SearchRequestRadius.minKm).toDouble(),
              label: '$radius km',
              semanticFormatterCallback: (value) =>
                  '${value.round()} kilómetros de radio de búsqueda',
              onChanged: (value) => _setRadius(value.round()),
            ),
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('RADIO DE BÚSQUEDA',
                  style: AppTypography.overline
                      .copyWith(color: AppColors.textPrimary)),
              SizedBox(height: compact ? 4 : 12),
              if (largeText)
                input
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    decrease,
                    const SizedBox(width: 8),
                    Expanded(child: input),
                    const SizedBox(width: 8),
                    increase,
                  ],
                ),
              const SizedBox(height: 4),
              if (largeText)
                Row(children: [decrease, Expanded(child: slider), increase])
              else
                slider,
              if (!compact)
                Text(
                  'De 5 a 2000 km desde la ubicación elegida.',
                  style: AppTypography.bodySm
                      .copyWith(color: AppColors.textPrimary),
                ),
            ],
          );
        },
      );

  Widget _stepButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
  }) =>
      IconButton(
        tooltip: label,
        onPressed: onPressed,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        style: IconButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          disabledForegroundColor: AppColors.disabledText,
          side: compact
              ? BorderSide.none
              : const BorderSide(color: AppColors.border),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        icon: AppLineIcon(icon, size: AppIconSize.action),
      );
}
