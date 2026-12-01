import 'package:flutter/material.dart';

import '../../../../shared/location/domain/entities/request_location_selection.dart';
import '../../../../shared/location/presentation/widgets/request_location_preview.dart';
import '../../domain/entities/search_request_radius.dart';
import 'request_radius_field.dart';

/// One map card owns the selected point and its editable geographic coverage.
class RequestSearchArea extends StatefulWidget {
  const RequestSearchArea({
    super.key,
    required this.controller,
    required this.selection,
    required this.onLocationTap,
    this.isLocating = false,
    this.errorMessage,
  });

  final TextEditingController controller;
  final RequestLocationSelection? selection;
  final VoidCallback onLocationTap;
  final bool isLocating;
  final String? errorMessage;

  @override
  State<RequestSearchArea> createState() => _RequestSearchAreaState();
}

class _RequestSearchAreaState extends State<RequestSearchArea> {
  late int _radiusKm;

  @override
  void initState() {
    super.initState();
    _radiusKm = SearchRequestRadius.parse(widget.controller.text) ??
        SearchRequestRadius.defaultKm;
    widget.controller.addListener(_updateRadius);
  }

  @override
  void didUpdateWidget(covariant RequestSearchArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_updateRadius);
      widget.controller.addListener(_updateRadius);
      _radiusKm =
          SearchRequestRadius.parse(widget.controller.text) ?? _radiusKm;
    }
  }

  void _updateRadius() {
    final radius = SearchRequestRadius.parse(widget.controller.text);
    if (radius != null && radius != _radiusKm) {
      setState(() => _radiusKm = radius);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_updateRadius);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RequestLocationPreview(
        selection: widget.selection,
        isLocating: widget.isLocating,
        errorMessage: widget.errorMessage,
        onTap: widget.onLocationTap,
        radiusMeters: _radiusKm * 1000.0,
        radiusControl:
            RequestRadiusField(controller: widget.controller, compact: true),
      );
}
