import 'dart:math' as math;

import '../models/models.dart';

/// Routes traced from real streets (OpenStreetMap via OSRM), the same file the backend ships.
class TracedRoutes {
  TracedRoutes(Map<String, dynamic> json) {
    for (final r in json['routes'] as List) {
      final m = r as Map<String, dynamic>;
      _routes['${m['branchId']}>${m['addressId']}'] = (
        points: [for (final p in m['points'] as List) GeoPoint(_d(p[0]), _d(p[1]))],
        streets: [
          for (final s in m['streets'] as List)
            (at: _d(s['at']), name: StreetName(s['en'] as String, s['ar'] as String)),
        ],
      );
    }
  }

  static double _d(Object? v) => (v as num).toDouble();

  final _routes = <String, ({List<GeoPoint> points, List<({double at, StreetName name})> streets})>{};

  List<GeoPoint>? route(String branchId, String addressId) => _routes['$branchId>$addressId']?.points;

  StreetName? street(String branchId, String addressId, double progress) {
    final r = _routes['$branchId>$addressId'];
    if (r == null || r.streets.isEmpty) return null;
    final at = progress.clamp(0.0, 1.0) * routeLength(r.points);
    var current = r.streets.first.name;
    for (final s in r.streets) {
      if (s.at <= at) current = s.name;
    }
    return current;
  }
}

double routeLength(List<GeoPoint> route) {
  var total = 0.0;
  for (var i = 0; i < route.length - 1; i++) {
    total += metresBetween(route[i], route[i + 1]);
  }
  return total;
}

/// Dart port of the backend's RouteService, used by demo mode: a street-like
/// path that alternates north-south and east-west legs, densified for smooth motion.
List<GeoPoint> simulateRoute(GeoPoint from, GeoPoint to, int seed) {
  final rnd = math.Random(seed);
  const legs = 6;
  final corners = <GeoPoint>[from];
  var lat = from.lat, lng = from.lng;
  for (var i = 1; i < legs; i++) {
    final t = i / legs;
    final wobble = 0.0006 * (rnd.nextDouble() - 0.5);
    if (i.isOdd) {
      lat = from.lat + (to.lat - from.lat) * t + wobble;
    } else {
      lng = from.lng + (to.lng - from.lng) * t + wobble;
    }
    corners.add(GeoPoint(lat, lng));
  }
  corners
    ..add(GeoPoint(to.lat, lng))
    ..add(to);
  final out = <GeoPoint>[];
  for (var i = 0; i < corners.length - 1; i++) {
    final a = corners[i], b = corners[i + 1];
    for (var k = 0; k < 12; k++) {
      final t = k / 12;
      out.add(GeoPoint(a.lat + (b.lat - a.lat) * t, a.lng + (b.lng - a.lng) * t));
    }
  }
  out.add(corners.last);
  return out;
}

double metresBetween(GeoPoint a, GeoPoint b) {
  const r = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(b.lat - a.lat), dLng = rad(b.lng - a.lng);
  final h =
      math.pow(math.sin(dLat / 2), 2) + math.cos(rad(a.lat)) * math.cos(rad(b.lat)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(h));
}

double headingBetween(GeoPoint a, GeoPoint b) {
  double rad(double d) => d * math.pi / 180;
  final y = math.sin(rad(b.lng - a.lng)) * math.cos(rad(b.lat));
  final x =
      math.cos(rad(a.lat)) * math.sin(rad(b.lat)) -
      math.sin(rad(a.lat)) * math.cos(rad(b.lat)) * math.cos(rad(b.lng - a.lng));
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

/// Point at [fraction] of the route's length, with its compass heading.
(GeoPoint, double) pointAlong(List<GeoPoint> route, double fraction) {
  var total = 0.0;
  for (var i = 0; i < route.length - 1; i++) {
    total += metresBetween(route[i], route[i + 1]);
  }
  var target = fraction.clamp(0.0, 1.0) * total;
  for (var i = 0; i < route.length - 1; i++) {
    final a = route[i], b = route[i + 1];
    final seg = metresBetween(a, b);
    if (target <= seg || i == route.length - 2) {
      final t = seg == 0 ? 0.0 : math.min(1.0, target / seg);
      return (GeoPoint(a.lat + (b.lat - a.lat) * t, a.lng + (b.lng - a.lng) * t), headingBetween(a, b));
    }
    target -= seg;
  }
  return (route.last, 0);
}
