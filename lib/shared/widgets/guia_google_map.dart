import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google;
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_typography.dart';
import 'maps_sdk/maps_sdk_stub.dart'
    if (dart.library.js_interop) 'maps_sdk/maps_sdk_web.dart';

/// Shared Google Maps surface for every map experience in the application.
class GuiaGoogleMap extends StatefulWidget {
  final LatLng initialCenter;
  final double initialZoom;
  final Set<google.Marker> markers;
  final Set<google.Circle> circles;
  final EdgeInsets padding;
  final bool interactive;
  final ValueChanged<google.GoogleMapController>? onMapCreated;
  final ValueChanged<LatLng>? onTap;
  final VoidCallback? onCameraMoveStarted;
  final ValueChanged<LatLng>? onCameraMove;
  final VoidCallback? onCameraIdle;
  final VoidCallback? onMapError;

  const GuiaGoogleMap({
    super.key,
    required this.initialCenter,
    required this.initialZoom,
    this.markers = const <google.Marker>{},
    this.circles = const <google.Circle>{},
    this.padding = EdgeInsets.zero,
    this.interactive = true,
    this.onMapCreated,
    this.onTap,
    this.onCameraMoveStarted,
    this.onCameraMove,
    this.onCameraIdle,
    this.onMapError,
  });

  @override
  State<GuiaGoogleMap> createState() => _GuiaGoogleMapState();
}

class _GuiaGoogleMapState extends State<GuiaGoogleMap> {
  late Future<void> _sdkReady;
  VoidCallback? _stopListening;
  bool _authorizationFailed = false;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _stopListening = listenForGoogleMapsErrors(() {
        if (!mounted) return;
        setState(() => _authorizationFailed = true);
        widget.onMapError?.call();
      });
      _sdkReady = _initializeSdk();
    }
  }

  @override
  void dispose() {
    _stopListening?.call();
    super.dispose();
  }

  Future<void> _initializeSdk() async {
    try {
      await ensureGoogleMapsReady();
    } catch (error) {
      debugPrint('Google Maps SDK: $error');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onMapError?.call();
      });
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return _buildMap();
    return FutureBuilder<void>(
      future: _sdkReady,
      builder: (context, snapshot) {
        if (snapshot.hasError || _authorizationFailed) {
          return ColoredBox(
            color: AppColors.background,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppLineIcon(AppIcons.map,
                        color: AppColors.textPrimary),
                    const SizedBox(height: 8),
                    Text('No pudimos cargar el mapa.',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySm),
                    TextButton(
                      onPressed: () => setState(() {
                        _sdkReady = _initializeSdk();
                      }),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        minimumSize: const Size(48, 48),
                      ),
                      child: Text('Reintentar',
                          style: AppTypography.bodySm
                              .copyWith(color: AppColors.textPrimary)),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const ColoredBox(
            color: AppColors.background,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return _buildMap();
      },
    );
  }

  Widget _buildMap() {
    return google.GoogleMap(
      initialCameraPosition: google.CameraPosition(
        target: google.LatLng(
          widget.initialCenter.latitude,
          widget.initialCenter.longitude,
        ),
        zoom: widget.initialZoom,
      ),
      markers: widget.markers,
      circles: widget.circles,
      padding: widget.padding,
      onMapCreated: widget.onMapCreated,
      onTap: widget.onTap == null
          ? null
          : (point) => widget.onTap!(LatLng(point.latitude, point.longitude)),
      onCameraMoveStarted: widget.onCameraMoveStarted,
      onCameraMove: widget.onCameraMove == null
          ? null
          : (position) => widget.onCameraMove!(
                LatLng(
                  position.target.latitude,
                  position.target.longitude,
                ),
              ),
      onCameraIdle: widget.onCameraIdle,
      compassEnabled: false,
      mapToolbarEnabled: false,
      myLocationButtonEnabled: false,
      rotateGesturesEnabled: false,
      scrollGesturesEnabled: widget.interactive,
      tiltGesturesEnabled: false,
      zoomControlsEnabled: false,
      zoomGesturesEnabled: widget.interactive,
    );
  }
}
