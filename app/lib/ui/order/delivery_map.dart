import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/app_config.dart';
import '../../data/models/models.dart';
import '../../data/services/route_sim.dart';
import '../../l10n/app_localizations.dart';
import '../core/tokens.dart';

LatLng _ll(GeoPoint p) => LatLng(p.lat, p.lng);

/// Fades the street map to light, nearly grey tones, so the route and markers lead.
const _quiet = ColorFilter.matrix([
  0.348, 0.456, 0.046, 0, 38, //
  0.136, 0.668, 0.046, 0, 38, //
  0.136, 0.456, 0.258, 0, 38, //
  0, 0, 0, 1, 0, //
]);

/// Live delivery map: the route from branch to door, the part already driven in
/// solid ink and the rest dashed, and a driver marker that glides between updates.
class DeliveryMap extends StatefulWidget {
  const DeliveryMap({super.key, required this.tracking, this.height = 320, this.inPage = true});

  final DeliveryTracking tracking;
  final double height;

  /// Inside a scrolling page: one finger or the wheel scrolls the page, two fingers move the map.
  final bool inPage;

  @override
  State<DeliveryMap> createState() => _DeliveryMapState();
}

class _DeliveryMapState extends State<DeliveryMap> with SingleTickerProviderStateMixin {
  final _map = MapController();
  // Updates arrive about once a second; gliding over the same interval keeps motion continuous.
  late final _glide = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
  // The marker glides along the route itself (not in a straight line), so it follows
  // the street around corners between updates.
  late double _from = widget.tracking.progress;
  late double _to = _from;
  bool _mapReady = false;

  List<LatLng> get _route => widget.tracking.route.map(_ll).toList();

  @override
  void didUpdateWidget(DeliveryMap old) {
    super.didUpdateWidget(old);
    final next = widget.tracking.progress;
    if (next != _to) {
      _from = next < _to ? next : _progress;
      _to = next;
      if (Jz.motion(context, 1) == Duration.zero) {
        _from = next;
      } else {
        _glide.forward(from: 0);
      }
    }
  }

  double get _progress {
    final t = _glide.isAnimating ? _glide.value : 1.0;
    return _from + (_to - _from) * t;
  }

  (GeoPoint, double) get _driver => pointAlong(widget.tracking.route, _progress);

  LatLng get _current => _ll(_driver.$1);

  void _fitRoute() {
    if (!_mapReady) return;
    _map.fitCamera(CameraFit.coordinates(coordinates: _route, padding: const EdgeInsets.fromLTRB(48, 72, 48, 48)));
  }

  @override
  void dispose() {
    _glide.dispose();
    super.dispose();
  }

  /// Splits the route at the point closest to the driver.
  (List<LatLng>, List<LatLng>) _split(LatLng driver) {
    final route = _route;
    var best = 0;
    var bestD = double.infinity;
    for (var i = 0; i < route.length; i++) {
      final d = (route[i].latitude - driver.latitude).abs() + (route[i].longitude - driver.longitude).abs();
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    final done = [...route.take(best + 1), driver];
    final left = [driver, ...route.skip(best + 1)];
    return (done, left);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = widget.tracking;
    final moving = t.status == OrderStatus.outForDelivery;

    return ClipRRect(
      borderRadius: BorderRadius.circular(Jz.radiusLg),
      child: SizedBox(
        height: widget.height,
        child: Stack(
          children: [
            FlutterMap(
              mapController: _map,
              options: MapOptions(
                backgroundColor: const Color(0xFFE6E9E1),
                initialCameraFit: CameraFit.coordinates(
                  coordinates: _route,
                  padding: const EdgeInsets.fromLTRB(48, 72, 48, 48),
                ),
                interactionOptions: InteractionOptions(
                  flags: widget.inPage
                      ? InteractiveFlag.pinchZoom | InteractiveFlag.pinchMove | InteractiveFlag.doubleTapZoom
                      : InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
                onMapReady: () => _mapReady = true,
              ),
              children: [
                ColorFiltered(
                  colorFilter: _quiet,
                  child: TileLayer(
                    urlTemplate: AppConfig.mapTiles,
                    retinaMode: RetinaMode.isHighDensity(context),
                    userAgentPackageName: 'com.jahez.jahez_app',
                    maxZoom: 19,
                  ),
                ),
                AnimatedBuilder(
                  animation: _glide,
                  builder: (context, _) {
                    final driver = _current;
                    final (done, left) = _split(driver);
                    return Stack(
                      children: [
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: left,
                              strokeWidth: 5,
                              color: Jz.pomegranate,
                              pattern: StrokePattern.dashed(segments: [10, 8]),
                            ),
                            Polyline(points: done, strokeWidth: 6, color: Jz.ink),
                          ],
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: _ll(t.origin),
                              width: 44,
                              height: 44,
                              child: const _Pin(icon: Icons.storefront, color: Jz.ink),
                            ),
                            Marker(
                              point: _ll(t.destination),
                              width: 44,
                              height: 44,
                              child: const _Pin(icon: Icons.home_rounded, color: Jz.pomegranate),
                            ),
                            Marker(
                              point: driver,
                              width: 72,
                              height: 72,
                              child: _DriverMarker(
                                moving: moving,
                                vehicle: t.driver.vehicleEn == 'Car' ? Icons.directions_car : Icons.delivery_dining,
                                // The scooter faces right; mirror it when heading west so it drives forwards.
                                facingEast: _driver.$2 > 0 && _driver.$2 < 180,
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
            // Required attribution for the map data and tiles.
            Positioned(
              right: 8,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  '© OpenStreetMap contributors',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontSize: 10, color: Jz.muted),
                ),
              ),
            ),
            PositionedDirectional(
              top: 12,
              end: 12,
              child: IconButton.filled(
                tooltip: l.recenter,
                onPressed: _fitRoute,
                style: IconButton.styleFrom(backgroundColor: Jz.surface, foregroundColor: Jz.ink),
                icon: const Icon(Icons.fit_screen_outlined),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.icon, required this.color});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [BoxShadow(color: Jz.ink.withValues(alpha: 0.25), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Icon(icon, color: Colors.white, size: 18),
    ),
  );
}

class _DriverMarker extends StatefulWidget {
  const _DriverMarker({required this.moving, required this.vehicle, required this.facingEast});
  final bool moving, facingEast;
  final IconData vehicle;

  @override
  State<_DriverMarker> createState() => _DriverMarkerState();
}

class _DriverMarkerState extends State<_DriverMarker> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_DriverMarker old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final on = widget.moving && Jz.motion(context, 1) != Duration.zero;
    if (on && !_pulse.isAnimating) _pulse.repeat();
    if (!on) _pulse.stop();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      if (widget.moving)
        AnimatedBuilder(
          animation: _pulse,
          builder: (_, _) => Container(
            width: 40 + 32 * _pulse.value,
            height: 40 + 32 * _pulse.value,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Jz.saffron.withValues(alpha: 0.35 * (1 - _pulse.value)),
            ),
          ),
        ),
      Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Jz.saffron, width: 3),
          boxShadow: [BoxShadow(color: Jz.ink.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: Transform.flip(
          flipX: !widget.facingEast,
          child: Icon(widget.vehicle, size: 24, color: Jz.ink),
        ),
      ),
    ],
  );
}
