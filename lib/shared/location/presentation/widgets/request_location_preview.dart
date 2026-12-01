import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../widgets/guia_map.dart';
import '../../domain/entities/request_location_selection.dart';

class RequestLocationPreview extends StatefulWidget {
  final RequestLocationSelection? selection;
  final VoidCallback onTap;
  final bool isLocating;
  final String? errorMessage;
  final double? radiusMeters;
  final Widget? radiusControl;

  const RequestLocationPreview({
    super.key,
    required this.selection,
    required this.onTap,
    this.isLocating = false,
    this.errorMessage,
    this.radiusMeters,
    this.radiusControl,
  });

  @override
  State<RequestLocationPreview> createState() => _RequestLocationPreviewState();
}

class _RequestLocationPreviewState extends State<RequestLocationPreview> {
  final _radiusPanelKey = GlobalKey();
  double _radiusPanelHeight = 148;
  bool _measurementQueued = false;

  void _measureRadiusPanel() {
    if (_measurementQueued) return;
    _measurementQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measurementQueued = false;
      if (!mounted) return;
      final box = _radiusPanelKey.currentContext?.findRenderObject();
      if (box is RenderBox &&
          box.hasSize &&
          (box.size.height - _radiusPanelHeight).abs() > 1) {
        setState(() => _radiusPanelHeight = box.size.height);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final selection = widget.selection;
    final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final emptyHeight = 148 + ((textScale - 1) * 64).clamp(0.0, 96.0);
    final selectedHeight = 168 + ((textScale - 1) * 44).clamp(0.0, 72.0);
    final semanticsLabel = widget.isLocating
        ? 'Obteniendo tu ubicación actual'
        : selection == null
            ? widget.errorMessage ?? 'Elegir ubicación para esta solicitud'
            : 'Cambiar ubicación para esta solicitud. Ubicación actual: '
                '${selection.displayLabel}. ${selection.sourceLabel}';

    if (widget.radiusControl != null) {
      _measureRadiusPanel();
      final mapHeight = math.max(400.0, _radiusPanelHeight + 220);
      final radiusPanel = NotificationListener<SizeChangedLayoutNotification>(
        onNotification: (_) {
          _measureRadiusPanel();
          return true;
        },
        child: SizeChangedLayoutNotifier(
          child: Material(
            key: _radiusPanelKey,
            color: AppColors.surface,
            elevation: 4,
            shadowColor: Colors.black.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: widget.radiusControl!,
            ),
          ),
        ),
      );
      return Material(
        key: const Key('request-location-preview'),
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (selection == null) ...[
              Semantics(
                button: true,
                label: semanticsLabel,
                excludeSemantics: true,
                child: InkWell(
                  onTap: widget.onTap,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: emptyHeight),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: _EmptyMapPreview(
                          isLocating: widget.isLocating,
                          errorMessage: widget.errorMessage),
                    ),
                  ),
                ),
              ),
              Padding(padding: const EdgeInsets.all(12), child: radiusPanel),
            ] else ...[
              SizedBox(
                height: mapHeight,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: GuiaMap(
                        point: LatLng(selection.latitude, selection.longitude),
                        height: double.infinity,
                        borderRadius: 0,
                        interactive: false,
                        showCoordinateLabel: false,
                        // Reserve the floating control and Google attribution.
                        mapPadding:
                            EdgeInsets.only(bottom: _radiusPanelHeight + 36),
                        radiusMeters: widget.radiusMeters,
                      ),
                    ),
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: PointerInterceptor(
                          intercepting: kIsWeb, child: radiusPanel),
                    ),
                  ],
                ),
              ),
              Semantics(
                button: true,
                label: semanticsLabel,
                excludeSemantics: true,
                child: InkWell(
                  onTap: widget.onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        const AppLineIcon(AppIcons.location,
                            size: AppIconSize.action,
                            color: AppColors.textPrimary),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(selection.displayLabel,
                                style: AppTypography.bodySm
                                    .copyWith(color: AppColors.textPrimary))),
                        const SizedBox(width: 8),
                        if (textScale <= 1.5) ...[
                          Text('Cambiar',
                              style: AppTypography.bodySm.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary)),
                          const SizedBox(width: 8),
                        ],
                        const AppLineIcon(AppIcons.edit,
                            size: AppIconSize.action,
                            color: AppColors.textPrimary),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: Material(
        key: const Key('request-location-preview'),
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          child: selection == null
              ? ConstrainedBox(
                  constraints: BoxConstraints(minHeight: emptyHeight),
                  child: _EmptyMapPreview(
                      isLocating: widget.isLocating,
                      errorMessage: widget.errorMessage))
              : SizedBox(
                  height: selectedHeight,
                  child: _buildSelectedMap(context, selection)),
        ),
      ),
    );
  }

  Widget _buildSelectedMap(
    BuildContext context,
    RequestLocationSelection selection,
  ) {
    final point = LatLng(selection.latitude, selection.longitude);
    final compactAction = MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(16) > 22;
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: RepaintBoundary(
            child: GuiaMap(
              point: point,
              height: double.infinity,
              borderRadius: 0,
              interactive: false,
              showCoordinateLabel: false,
              mapPadding: const EdgeInsets.only(bottom: 72),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.96),
              border: const Border(
                top: BorderSide(color: AppColors.border),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.location_on_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selection.displayLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title.copyWith(fontSize: 14),
                      ),
                      Text(
                        selection.sourceLabel,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.meta,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (!compactAction) ...[
                  Text(
                    'Cambiar',
                    style: AppTypography.label.copyWith(
                      color: AppColors.primaryInk,
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyMapPreview extends StatelessWidget {
  final bool isLocating;
  final String? errorMessage;

  const _EmptyMapPreview({
    required this.isLocating,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(painter: _MapGridPainter()),
        ),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.primaryMuted,
                  shape: BoxShape.circle,
                ),
                child: isLocating
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.primary,
                        ),
                      )
                    : const Icon(
                        AppIcons.account,
                        color: AppColors.primary,
                        size: 26,
                      ),
              ),
              const SizedBox(height: 10),
              Text(
                isLocating
                    ? 'Obteniendo tu ubicación actual…'
                    : errorMessage != null
                        ? 'No pudimos ubicarte'
                        : 'Define dónde necesitas el repuesto',
                textAlign: TextAlign.center,
                style: AppTypography.title,
              ),
              const SizedBox(height: 2),
              Text(
                isLocating
                    ? 'Esto puede tardar unos segundos'
                    : errorMessage ?? 'Elegir ubicación',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(
                  color: AppColors.primaryInk,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.grey200
      ..strokeWidth = 1;
    for (double x = -40; x < size.width + 40; x += 44) {
      canvas.drawLine(Offset(x, 0), Offset(x + 72, size.height), paint);
    }
    for (double y = 14; y < size.height; y += 36) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y - 18), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
